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
printf 'mock PNG payload\n' > "${@: -1}"
MOCK_FFMPEG
cat > "$TMP/bin/tesseract" <<'MOCK_TESSERACT'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "${MOCK_OCR_TEXT:-⌘ MAC Desktop}"
MOCK_TESSERACT
chmod +x "$TMP/bin/"*
export PATH="$TMP/bin:$PATH"
export QEMU_ARGUMENT_LOG="$TMP/qemu-arguments.log"
export OVMF_CODE_PATH="$TMP/ovmf/code.fd" OVMF_VARS_PATH="$TMP/ovmf/vars.fd"
export QEMU_SMOKE_OUTPUT_DIR="$TMP/output" QEMU_SMOKE_TIMEOUT_SECONDS=2
export QEMU_SMOKE_INTERVAL_SECONDS=1 QEMU_SMOKE_MIN_BOOT_SECONDS=0
export QEMU_SMOKE_FIRMWARES="bios uefi" QEMU_SYSTEM_X86_64="$TMP/bin/qemu-system-x86_64"
bash "$SCRIPT" "$TMP/test.iso" >/dev/null
test -s "$TMP/output/mac-qemu-bios.png"
test -s "$TMP/output/mac-qemu-uefi.png"
grep -Fq -- '-boot d' "$QEMU_ARGUMENT_LOG"
grep -Fq "$OVMF_CODE_PATH" "$QEMU_ARGUMENT_LOG"
grep -Fq "$OVMF_VARS_PATH" "$QEMU_ARGUMENT_LOG"
echo "QEMU smoke-test harness passed (BIOS, UEFI/OVMF arguments, screenshot and OCR detection)."
