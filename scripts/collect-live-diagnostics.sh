#!/usr/bin/env bash
set -uo pipefail

# Collect non-invasive diagnostics from a running MAC OS live session.
# This script observes current state only; it never suspends, reboots, or
# changes network, audio, display, GNOME, or user data settings.

OUT="${1:-$HOME/mac-os-live-diagnostics-$(date -u +%Y%m%dT%H%M%SZ).txt}"
umask 077
if ! : >"$OUT"; then
  echo "Cannot write diagnostics report: $OUT" >&2
  exit 1
fi

capture() {
  local title="$1"
  shift
  {
    printf '\n## %s\n' "$title"
    if command -v "$1" >/dev/null 2>&1; then
      "$@" 2>&1 || printf '(command exited with status %s)\n' "$?"
    else
      printf 'Not available: %s\n' "$1"
    fi
  } >>"$OUT"
}

capture "Operating system" cat /etc/os-release
capture "Kernel" uname -a
{
  printf '\n## Firmware mode\n'
  if [[ -d /sys/firmware/efi ]]; then
    printf 'UEFI (EFI runtime directory is present)\n'
  else
    printf 'Legacy BIOS or firmware mode not exposed by this environment\n'
  fi
} >>"$OUT"
capture "GNOME and session" bash -c 'printf "Session type: %s\n" "${XDG_SESSION_TYPE:-unknown}"; gnome-shell --version 2>&1 || true'
capture "MAC GNOME extension state" gnome-extensions info mac-shell@macos-project
capture "Enabled GNOME extensions" gnome-extensions list --enabled
capture "MAC application launchers" bash -c 'for app in mac-notes gnome-extensions; do command -v "$app" || true; done; ls -l /usr/share/applications/mac-notes.desktop /usr/share/applications/mac-desktop-settings.desktop 2>&1'
capture "MAC Notes local storage" bash -c 'p="$HOME/.local/share/mac-os/notes.json"; if [[ -e "$p" ]]; then stat -c "mode=%a owner=%U group=%G size=%s path=%n" "$p"; else echo "No Notes file yet; create and save a note in the app first."; fi'
capture "Audio services" systemctl --user is-active pipewire.service pipewire-pulse.service wireplumber.service
capture "Audio devices and routing" wpctl status
capture "PulseAudio compatibility" pactl info
capture "NetworkManager state" nmcli general status
capture "Network device state (no MAC addresses)" nmcli -t -f TYPE,STATE device status
capture "Graphics controllers and kernel drivers" bash -c 'if command -v lspci >/dev/null 2>&1; then lspci -nnk | grep -A3 -Ei "VGA compatible controller|3D controller|Display controller" || true; else echo "lspci is not installed"; fi'
capture "Graphics renderer (if available)" glxinfo -B
capture "Firmware load errors" bash -c 'journalctl -k -b --no-pager -o cat 2>/dev/null | grep -Ei "failed to load.*firmware|firmware.*(failed|not found)|Direct firmware load.*failed" | tail -n 50 || true'
capture "Suspend capability (observation only)" bash -c 'printf "Supported power states: "; cat /sys/power/state 2>/dev/null || echo unavailable; printf "Memory sleep modes: "; cat /sys/power/mem_sleep 2>/dev/null || echo unavailable'
capture "Recent user-session warnings" journalctl --user -b -p warning --no-pager -n 60
capture "Recent kernel warnings" journalctl -k -b -p warning --no-pager -n 60

{
  printf '\n## Manual checks still required\n'
  printf '%s\n' \
    '- Confirm the live GNOME desktop is visually usable in both QEMU and VirtualBox.' \
    '- Test Notes editing, Ctrl+N, autosave after waiting, close/reopen persistence, deletion confirmation, and screen-reader labels.' \
    '- Test Dock launch, auto-hide, favorites, keyboard navigation, and Settings persistence.' \
    '- Open Home and Downloads from the MAC panel menu in Files.' \
    '- Play a test sound and record a microphone sample where input is available.' \
    '- Resize the VM display, test full-screen, then attempt suspend/resume only when safe for that VM.' \
    '- A virtual Ethernet adapter does not verify physical Wi-Fi firmware compatibility.' \
    '- Review this report before sharing; it can contain device names, local usernames, and diagnostic log text.'
} >>"$OUT"

chmod 600 "$OUT"
printf 'Diagnostics report saved to: %s\n' "$OUT"
printf 'This report is observational; manual UI, audio, and suspend tests are still required.\n'
