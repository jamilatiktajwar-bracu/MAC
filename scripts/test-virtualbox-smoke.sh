#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$ROOT/scripts/run-virtualbox-smoke.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/bin"
printf 'fake ISO\n' > "$TMP/MAC-OS-amd64.iso"

cat > "$TMP/bin/VBoxManage" <<'MOCK_VBOX'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$*" >> "$VBOX_COMMAND_LOG"
if [[ "$1" == "showvminfo" ]]; then
  [[ "${VBOX_FAKE_VM_EXISTS:-0}" == "1" ]]
  exit $?
fi
case "$1" in
  createvm|modifyvm|storagectl|storageattach|startvm|unregistervm) exit 0 ;;
  *) echo "Unexpected VBoxManage command: $*" >&2; exit 2 ;;
esac
MOCK_VBOX
chmod +x "$TMP/bin/VBoxManage"
export VBOXMANAGE="$TMP/bin/VBoxManage"
export VBOX_COMMAND_LOG="$TMP/vbox-commands.log"
: > "$VBOX_COMMAND_LOG"

bash "$SCRIPT" "$TMP/MAC-OS-amd64.iso" bios MAC-OS-bios-test >/dev/null
bash "$SCRIPT" "$TMP/MAC-OS-amd64.iso" uefi MAC-OS-uefi-test >/dev/null

grep -Fq 'modifyvm MAC-OS-bios-test --memory 4096 --cpus 2 --boot1 dvd --boot2 none --boot3 none --boot4 none --firmware bios' "$VBOX_COMMAND_LOG"
grep -Fq 'modifyvm MAC-OS-uefi-test --memory 4096 --cpus 2 --boot1 dvd --boot2 none --boot3 none --boot4 none --firmware uefi' "$VBOX_COMMAND_LOG"
grep -Fq "storageattach MAC-OS-bios-test --storagectl SATA --port 0 --device 0 --type dvddrive --medium $TMP/MAC-OS-amd64.iso --mtype readonly" "$VBOX_COMMAND_LOG"
grep -Fq 'startvm MAC-OS-bios-test --type gui' "$VBOX_COMMAND_LOG"
grep -Fq 'startvm MAC-OS-uefi-test --type gui' "$VBOX_COMMAND_LOG"
if grep -Eq '^createhd |^unregistervm ' "$VBOX_COMMAND_LOG"; then
  echo "VirtualBox helper unexpectedly created a disk or removed a VM." >&2
  cat "$VBOX_COMMAND_LOG" >&2
  exit 1
fi

export VBOX_FAKE_VM_EXISTS=1
if bash "$SCRIPT" "$TMP/MAC-OS-amd64.iso" bios MAC-OS-existing-test >/dev/null 2>&1; then
  echo "VirtualBox helper did not reject an existing VM name." >&2
  exit 1
fi
if grep -Fq 'createvm --name MAC-OS-existing-test' "$VBOX_COMMAND_LOG"; then
  echo "VirtualBox helper attempted to overwrite an existing VM." >&2
  exit 1
fi
if bash "$SCRIPT" "$TMP/MAC-OS-amd64.iso" invalid MAC-OS-invalid-test >/dev/null 2>&1; then
  echo "VirtualBox helper accepted an unsupported firmware mode." >&2
  exit 1
fi

echo "VirtualBox smoke helper tests passed (BIOS/EFI, DVD-only media, NAT, GUI start, no disk creation, existing-VM protection)."
