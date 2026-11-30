#!/usr/bin/env bash
set -euo pipefail

ISO="${1:-}"
FIRMWARE="${2:-bios}"
VM_NAME="${3:-MAC-OS-${FIRMWARE}-$(date -u +%Y%m%dT%H%M%SZ)}"
VBOXMANAGE="${VBOXMANAGE:-VBoxManage}"

if [[ -z "$ISO" || ! -r "$ISO" || ! -s "$ISO" ]]; then
  echo "ISO is missing, unreadable, or empty: ${ISO:-<not specified>}" >&2
  echo "Usage: $0 path/to/MAC-OS-amd64.iso [bios|uefi] [vm-name]" >&2
  exit 1
fi
case "$FIRMWARE" in
  bios) VBOX_FIRMWARE="bios" ;;
  uefi) VBOX_FIRMWARE="efi" ;;
  *) echo "Unknown firmware '$FIRMWARE'; use bios or uefi." >&2; exit 2 ;;
esac
if ! command -v "$VBOXMANAGE" >/dev/null 2>&1; then
  echo "VBoxManage not found. Install Oracle VirtualBox and ensure VBoxManage is on PATH." >&2
  exit 1
fi
if [[ -z "$VM_NAME" || "$VM_NAME" == *"/"* ]]; then
  echo "VM name must be non-empty and must not contain a slash." >&2
  exit 2
fi

ISO_DIR="$(cd "$(dirname "$ISO")" && pwd)"
ISO="$ISO_DIR/$(basename "$ISO")"
if "$VBOXMANAGE" showvminfo "$VM_NAME" >/dev/null 2>&1; then
  echo "VirtualBox VM already exists: $VM_NAME" >&2
  echo "Choose another VM name; this helper will not modify or overwrite an existing VM." >&2
  exit 1
fi

created=0
keep_vm=0
cleanup() {
  if (( created == 1 && keep_vm == 0 )); then
    "$VBOXMANAGE" unregistervm "$VM_NAME" --delete >/dev/null 2>&1 || true
  fi
}
trap cleanup EXIT

"$VBOXMANAGE" createvm --name "$VM_NAME" --ostype Debian_64 --register
created=1
"$VBOXMANAGE" modifyvm "$VM_NAME" \
  --memory 4096 --cpus 2 \
  --boot1 dvd --boot2 none --boot3 none --boot4 none \
  --firmware "$VBOX_FIRMWARE" \
  --graphicscontroller vmsvga --vram 128 \
  --nic1 nat
"$VBOXMANAGE" storagectl "$VM_NAME" --name SATA --add sata --controller IntelAHCI --portcount 2
"$VBOXMANAGE" storageattach "$VM_NAME" \
  --storagectl SATA --port 0 --device 0 --type dvddrive \
  --medium "$ISO" --mtype readonly

echo "Starting disposable MAC OS live-test VM:"
echo "  Name: $VM_NAME"
echo "  Firmware: $FIRMWARE"
echo "  ISO: $ISO"
echo "  Memory: 4096 MB; CPUs: 2; Network: NAT"
echo "  Virtual hard disk: none (live-session testing only)"
"$VBOXMANAGE" startvm "$VM_NAME" --type gui
keep_vm=1
echo "VirtualBox VM started. It remains registered for manual testing and evidence collection."
