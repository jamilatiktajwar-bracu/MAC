#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ISO="${1:-$ROOT/MAC-OS-amd64.iso}"
QEMU_BIN="${QEMU_SYSTEM_X86_64:-qemu-system-x86_64}"
OUTPUT_DIR="${QEMU_SMOKE_OUTPUT_DIR:-$ROOT/qemu-smoke-evidence}"
TIMEOUT_SECONDS="${QEMU_SMOKE_TIMEOUT_SECONDS:-480}"
INTERVAL_SECONDS="${QEMU_SMOKE_INTERVAL_SECONDS:-15}"
MIN_BOOT_SECONDS="${QEMU_SMOKE_MIN_BOOT_SECONDS:-90}"
KVM_DEVICE="${QEMU_KVM_DEVICE_PATH:-/dev/kvm}"
FIRMWARE_MODES="${QEMU_SMOKE_FIRMWARES:-bios uefi}"
if [[ ! -s "$ISO" ]]; then echo "ISO missing or empty: $ISO" >&2; exit 1; fi
for tool in xvfb-run ffmpeg tesseract python3; do
  command -v "$tool" >/dev/null 2>&1 || { echo "Missing QEMU smoke-test tool: $tool" >&2; exit 1; }
done
command -v "$QEMU_BIN" >/dev/null 2>&1 || { echo "QEMU binary not found: $QEMU_BIN" >&2; exit 1; }
if ! [[ "$TIMEOUT_SECONDS" =~ ^[0-9]+$ && "$INTERVAL_SECONDS" =~ ^[1-9][0-9]*$ && "$MIN_BOOT_SECONDS" =~ ^[0-9]+$ ]]; then
  echo "QEMU smoke timeout/interval values must be integer seconds." >&2; exit 1
fi
mkdir -p "$OUTPUT_DIR"
find_ovmf() {
  local kind="$1" override candidate
  if [[ "$kind" == code ]]; then
    override="${OVMF_CODE_PATH:-}"
    for candidate in "$override" /usr/share/OVMF/OVMF_CODE_4M.fd /usr/share/OVMF/OVMF_CODE.fd /usr/share/edk2/ovmf/OVMF_CODE.fd; do
      if [[ -n "$candidate" && -s "$candidate" ]]; then printf '%s\n' "$candidate"; return 0; fi
    done
  else
    override="${OVMF_VARS_PATH:-}"
    for candidate in "$override" /usr/share/OVMF/OVMF_VARS_4M.fd /usr/share/OVMF/OVMF_VARS.fd /usr/share/edk2/ovmf/OVMF_VARS.fd; do
      if [[ -n "$candidate" && -s "$candidate" ]]; then printf '%s\n' "$candidate"; return 0; fi
    done
  fi
  return 1
}
run_firmware() {
  local firmware="$1" code="" vars=""
  if [[ "$firmware" == uefi ]]; then
    code="$(find_ovmf code)" || { echo "UEFI OVMF code firmware not found; install ovmf or set OVMF_CODE_PATH." >&2; return 1; }
    vars="$(find_ovmf vars)" || { echo "UEFI OVMF variable template not found; install ovmf or set OVMF_VARS_PATH." >&2; return 1; }
  fi
  echo "Starting QEMU visual live-desktop smoke test: $firmware"
  xvfb-run -a -s "-screen 0 1280x800x24" bash -c '
    set -euo pipefail
    iso="$1"; firmware="$2"; qemu_bin="$3"; out_dir="$4"
    timeout_seconds="$5"; interval_seconds="$6"; min_boot_seconds="$7"
    ovmf_code="$8"; ovmf_vars="$9"; kvm_device="${10}"
    mkdir -p "$out_dir"
    screenshot="$out_dir/mac-qemu-${firmware}.png"
    ocr_report="$out_dir/mac-qemu-${firmware}.ocr.txt"
    qemu_log="$out_dir/mac-qemu-${firmware}.log"
    vars_copy=""
    cleanup() {
      if [[ -n "${qemu_pid:-}" ]] && kill -0 "$qemu_pid" 2>/dev/null; then
        kill "$qemu_pid" 2>/dev/null || true
        wait "$qemu_pid" 2>/dev/null || true
      fi
      if [[ -n "$vars_copy" ]]; then rm -f "$vars_copy"; fi
    }
    trap cleanup EXIT
    qemu_args=()
    if [[ -e "$kvm_device" && -r "$kvm_device" && -w "$kvm_device" ]]; then
      qemu_args+=(-enable-kvm); echo "Acceleration: KVM" > "$qemu_log"
    else
      qemu_args+=(-accel tcg,thread=multi); echo "Acceleration: TCG" > "$qemu_log"
    fi
    if [[ "$firmware" == uefi ]]; then
      vars_copy="$(mktemp "${TMPDIR:-/tmp}/mac-ovmf-vars.XXXXXX.fd")"
      cp "$ovmf_vars" "$vars_copy"
      qemu_args+=(-drive "if=pflash,format=raw,readonly=on,file=$ovmf_code" -drive "if=pflash,format=raw,file=$vars_copy")
    fi
    "$qemu_bin" "${qemu_args[@]}" \
      -name "MAC OS ${firmware} live smoke" -m 4096 -smp 2 \
      -cdrom "$iso" -boot d -vga virtio \
      -nic user,model=virtio-net-pci \
      -display gtk,full-screen=on,gl=off \
      -monitor none -serial none -no-reboot \
      >>"$qemu_log" 2>&1 &
    qemu_pid=$!
    elapsed=0; desktop_seen=0
    while (( elapsed <= timeout_seconds )); do
      if ! kill -0 "$qemu_pid" 2>/dev/null; then
        echo "QEMU exited before MAC desktop branding was detected ($firmware)." >&2
        cat "$qemu_log" >&2; exit 1
      fi
      if (( elapsed >= min_boot_seconds )); then
        if ffmpeg -nostdin -hide_banner -loglevel error -y -f x11grab \
          -video_size 1280x800 -i "$DISPLAY" -frames:v 1 "$screenshot" >/dev/null 2>&1 && [[ -s "$screenshot" ]]; then
          python3 - "$screenshot" <<'PY'
import struct
import sys

path = sys.argv[1]
with open(path, "rb") as image:
    header = image.read(24)
if len(header) != 24 or header[:8] != b"\x89PNG\r\n\x1a\n" or header[12:16] != b"IHDR":
    raise SystemExit(f"QEMU screenshot is not a valid PNG: {path}")
width, height = struct.unpack(">II", header[16:24])
if width < 1024 or height < 600:
    raise SystemExit(f"QEMU screenshot is unexpectedly small ({width}x{height}): {path}")
print(f"Validated QEMU screenshot PNG: {width}x{height}")
PY
          ocr_text="$(tesseract "$screenshot" stdout 2>/dev/null || true)"
          printf '%s\n' "$ocr_text" > "$ocr_report"
          if grep -Eiq "(^|[^[:alnum:]])mac([^[:alnum:]]|$)" <<<"$ocr_text" && grep -Eiq "(^|[^[:alnum:]])activities([^[:alnum:]]|$)" <<<"$ocr_text"; then
            desktop_seen=1
            echo "Detected MAC branding and GNOME Activities in QEMU guest display ($firmware, after ${elapsed}s)."
            break
          fi
        fi
      fi
      sleep "$interval_seconds"; elapsed=$((elapsed + interval_seconds))
    done
    if (( desktop_seen != 1 )); then
      echo "Timed out waiting for visible MAC desktop branding ($firmware, ${timeout_seconds}s)." >&2
      echo "Last OCR output:" >&2; cat "$ocr_report" >&2 2>/dev/null || true
      echo "QEMU log:" >&2; cat "$qemu_log" >&2; exit 1
    fi
  ' _ "$ISO" "$firmware" "$QEMU_BIN" "$OUTPUT_DIR" "$TIMEOUT_SECONDS" "$INTERVAL_SECONDS" "$MIN_BOOT_SECONDS" "$code" "$vars" "$KVM_DEVICE"
}
for firmware in $FIRMWARE_MODES; do
  case "$firmware" in bios|uefi) run_firmware "$firmware" ;; *) echo "Unsupported firmware mode: $firmware" >&2; exit 2 ;; esac
done
echo "QEMU BIOS/UEFI visual live-desktop smoke tests passed. Evidence: $OUTPUT_DIR"
