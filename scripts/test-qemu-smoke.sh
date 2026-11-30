#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$ROOT/scripts/run-qemu-smoke.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/bin" "$TMP/ovmf" "$TMP/output"
printf 'fake ISO\n' > "$TMP/test.iso"
printf 'OVMF code\n' > "$TMP/ovmf/code.fd"
printf 'OVMF vars\n' > "$TMP/ovmf/vars.fd"
cat > "$TMP/bin/xvfb-run" <<'MOCK_XVFB'
#!/usr/bin/env bash
set -euo pipefail
while [[ "${1:-}" == -* ]]; do
  case "$1" in -a) shift ;; -s) shift 2 ;; *) break ;; esac
done
export DISPLAY=:99
exec "$@"
MOCK_XVFB
cat > "$TMP/bin/qemu-system-x86_64" <<'MOCK_QEMU'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$*" >> "$QEMU_ARGUMENT_LOG"
trap 'exit 0' TERM INT
while :; do sleep 1 & wait "$!"; done
MOCK_QEMU
cat > "$TMP/bin/ffmpeg" <<'MOCK_FFMPEG'
#!/usr/bin/env bash
set -euo pipefail
python3 - "${@: -1}" <<'PY'
import struct
import sys
import zlib

width, height = 1280, 800
def chunk(kind, payload):
    body = kind + payload
    return struct.pack(">I", len(payload)) + body + struct.pack(">I", zlib.crc32(body) & 0xffffffff)

row = b"\x00" + (b"\x30\x50\x70" * width)
png = (
    b"\x89PNG\r\n\x1a\n"
    + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0))
    + chunk(b"IDAT", zlib.compress(row * height))
    + chunk(b"IEND", b"")
)
with open(sys.argv[1], "wb") as output:
    output.write(png)
PY
MOCK_FFMPEG
cat > "$TMP/bin/tesseract" <<'MOCK_TESSERACT'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "${MOCK_OCR_TEXT:-⌘ MAC Activities Desktop}"
MOCK_TESSERACT
chmod +x "$TMP/bin/"*
export PATH="$TMP/bin:$PATH"
export QEMU_ARGUMENT_LOG="$TMP/qemu-arguments.log"
export OVMF_CODE_PATH="$TMP/ovmf/code.fd" OVMF_VARS_PATH="$TMP/ovmf/vars.fd"
export QEMU_SMOKE_OUTPUT_DIR="$TMP/output" QEMU_SMOKE_TIMEOUT_SECONDS=2
export QEMU_KVM_DEVICE_PATH="$TMP/no-kvm-device"
export QEMU_SMOKE_BOOT_MENU_KEY=0
export QEMU_SMOKE_BOOT_MENU_DELAY_SECONDS=0
export QEMU_SMOKE_INTERVAL_SECONDS=1 QEMU_SMOKE_MIN_BOOT_SECONDS=0
export QEMU_SMOKE_FIRMWARES="bios uefi" QEMU_SYSTEM_X86_64="$TMP/bin/qemu-system-x86_64"
bash "$SCRIPT" "$TMP/test.iso" >/dev/null
test -s "$TMP/output/mac-qemu-bios.png"
test -s "$TMP/output/mac-qemu-uefi.png"
grep -Eiq "(^|[^[:alnum:]])mac([^[:alnum:]]|$)" "$TMP/output/mac-qemu-bios.ocr.txt"
grep -Eiq "(^|[^[:alnum:]])activities([^[:alnum:]]|$)" "$TMP/output/mac-qemu-bios.ocr.txt"
grep -Eiq "(^|[^[:alnum:]])mac([^[:alnum:]]|$)" "$TMP/output/mac-qemu-uefi.ocr.txt"
grep -Eiq "(^|[^[:alnum:]])activities([^[:alnum:]]|$)" "$TMP/output/mac-qemu-uefi.ocr.txt"
python3 - "$TMP/output/mac-qemu-bios.png" "$TMP/output/mac-qemu-uefi.png" <<'PY'
import struct
import sys
for path in sys.argv[1:]:
    with open(path, "rb") as image:
        header = image.read(24)
    assert header[:8] == b"\x89PNG\r\n\x1a\n", f"invalid PNG signature: {path}"
    width, height = struct.unpack(">II", header[16:24])
    assert (width, height) == (1280, 800), f"unexpected screenshot dimensions: {path}: {width}x{height}"
PY
if ! grep -Fq -- '-accel tcg,thread=multi' "$QEMU_ARGUMENT_LOG"; then
  echo "QEMU harness did not select the TCG fallback when KVM was unavailable." >&2
  cat "$QEMU_ARGUMENT_LOG" >&2
  exit 1
fi
if ! grep -Fq -- '-vga std' "$QEMU_ARGUMENT_LOG"; then
  echo "QEMU smoke harness must use the compatibility standard VGA adapter." >&2
  cat "$QEMU_ARGUMENT_LOG" >&2
  exit 1
fi
if ! grep -Fq -- '-display gtk,gl=off,zoom-to-fit=on' "$QEMU_ARGUMENT_LOG"; then
  echo "QEMU smoke harness must use the windowed, zoom-to-fit GTK display." >&2
  cat "$QEMU_ARGUMENT_LOG" >&2
  exit 1
fi
if ! grep -Fq -- '-boot d' "$QEMU_ARGUMENT_LOG"; then
  echo "QEMU harness did not boot the test ISO from the virtual optical drive." >&2
  cat "$QEMU_ARGUMENT_LOG" >&2
  exit 1
fi
if ! grep -Fq -- "-drive if=pflash,format=raw,readonly=on,file=$OVMF_CODE_PATH" "$QEMU_ARGUMENT_LOG"; then
  echo "QEMU UEFI command did not use the configured read-only OVMF code image." >&2
  cat "$QEMU_ARGUMENT_LOG" >&2
  exit 1
fi
if ! grep -Fq -- '-drive if=pflash,format=raw,file=' "$QEMU_ARGUMENT_LOG" || ! grep -Fq 'mac-ovmf-vars.' "$QEMU_ARGUMENT_LOG"; then
  echo "QEMU UEFI command did not use an isolated copy of the OVMF variable store." >&2
  cat "$QEMU_ARGUMENT_LOG" >&2
  exit 1
fi
# Exercise the KVM branch with a readable/writable test device.
touch "$TMP/kvm-device"
export QEMU_KVM_DEVICE_PATH="$TMP/kvm-device"
export QEMU_SMOKE_FIRMWARES="bios"
bash "$SCRIPT" "$TMP/test.iso" >/dev/null
if ! grep -Fq -- '-enable-kvm' "$QEMU_ARGUMENT_LOG"; then
  echo "QEMU harness did not enable KVM when the configured device was accessible." >&2
  cat "$QEMU_ARGUMENT_LOG" >&2
  exit 1
fi

# A screenshot without the MAC marker must be treated as a failed visual boot.
export MOCK_OCR_TEXT="No desktop branding detected"
export QEMU_KVM_DEVICE_PATH="$TMP/no-kvm-device"
export QEMU_SMOKE_TIMEOUT_SECONDS=0
export QEMU_SMOKE_FIRMWARES="bios"
if bash "$SCRIPT" "$TMP/test.iso" >"$TMP/negative-ocr.log" 2>&1; then
  echo "QEMU harness incorrectly accepted a screenshot without MAC branding." >&2
  exit 1
fi
if ! grep -Fq "Timed out waiting for visible MAC desktop branding" "$TMP/negative-ocr.log"; then
  echo "QEMU harness failed for an unexpected reason in the negative OCR test." >&2
  cat "$TMP/negative-ocr.log" >&2
  exit 1
fi

# MAC text alone can be a boot splash; it must not count as the GNOME desktop.
export MOCK_OCR_TEXT="MAC OS boot splash"
if bash "$SCRIPT" "$TMP/test.iso" >"$TMP/splash-ocr.log" 2>&1; then
  echo "QEMU harness incorrectly accepted a MAC-only splash as the live desktop." >&2
  exit 1
fi
if ! grep -Fq "Timed out waiting for visible MAC desktop branding" "$TMP/splash-ocr.log"; then
  echo "QEMU harness failed for an unexpected reason in the splash-only OCR test." >&2
  cat "$TMP/splash-ocr.log" >&2
  exit 1
fi

python3 "$ROOT/scripts/test-qemu-send-key.py"

echo "QEMU smoke-test harness passed (BIOS, UEFI/OVMF, valid PNG, TCG/KVM paths, desktop/splash OCR, and QMP Enter injection)."
