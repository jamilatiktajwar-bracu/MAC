#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_SCRIPT="$ROOT/scripts/build-iso.sh"
PACKAGE_LIST="$ROOT/config/package-lists/mac-desktop.list.chroot"
WORKFLOW="$ROOT/.github/workflows/build-iso.yml"
SECURITY_SOURCE="deb https://security.debian.org/debian-security trixie-security main contrib non-free non-free-firmware"

if grep -Fq -- '--linux-packages none' "$BUILD_SCRIPT"; then
  echo "live-build kernel installation must not be disabled." >&2
  exit 1
fi
grep -Fq -- '--linux-packages linux-image' "$BUILD_SCRIPT"
grep -Fqx 'linux-image-amd64' "$PACKAGE_LIST"
grep -Fqx 'python3-gi' "$PACKAGE_LIST"
grep -Fqx 'gir1.2-gtk-4.0' "$PACKAGE_LIST"
grep -Fqx 'gir1.2-adw-1' "$PACKAGE_LIST"
grep -Fqx 'libadwaita-1-0' "$PACKAGE_LIST"
grep -Fq 'python3-gi' "$BUILD_SCRIPT"
grep -Fq 'gir1.2-gtk-4.0' "$BUILD_SCRIPT"
for package in gir1.2-adw-1 libadwaita-1-0 network-manager network-manager-gnome wpasupplicant pciutils mesa-utils at-spi2-core orca speech-dispatcher speech-dispatcher-espeak-ng; do
  grep -Fq "$package" "$BUILD_SCRIPT"
  if ! grep -Fqx "$package" "$PACKAGE_LIST"; then
    echo "Required Notes/network runtime package missing from package list: $package" >&2
    exit 1
  fi
done
for package in pciutils mesa-utils pipewire-audio pipewire-pulse wireplumber alsa-utils pulseaudio-utils firmware-iwlwifi firmware-brcm80211 firmware-atheros firmware-realtek firmware-mediatek firmware-intel-sound firmware-sof-signed firmware-intel-graphics firmware-amd-graphics; do
  grep -Fqx "$package" "$PACKAGE_LIST"
done
grep -Fq 'binary/live/vmlinuz' "$BUILD_SCRIPT"
grep -Fq 'binary/live/initrd.img' "$BUILD_SCRIPT"
grep -Fq 'unsquashfs -f -d "$APT_SOURCE_TMP" "$LIVE_ROOTFS" etc/apt var/lib/dpkg/status' "$BUILD_SCRIPT"
grep -Fq 'dpkg-query --admindir="$DPKG_ADMIN_DIR"' "$BUILD_SCRIPT"
grep -Fq 'VERIFIED_LIVE_PACKAGES=' "$BUILD_SCRIPT"
grep -Fq 'echo "Verified installed live-image packages: $VERIFIED_LIVE_PACKAGES"' "$BUILD_SCRIPT"
if grep -Fq '$VERIFIED_HARDWARE_PACKAGES' "$BUILD_SCRIPT"; then
  echo "ISO build summary references an obsolete package-list variable." >&2
  exit 1
fi
grep -Fq -- '--apt-secure true' "$BUILD_SCRIPT"
grep -Fq -- '--bootloaders "syslinux grub-efi"' "$BUILD_SCRIPT"
grep -Fq 'grub-efi-ia32-bin' "$WORKFLOW"
grep -Fq 'dosfstools' "$WORKFLOW"
grep -Fq 'librsvg2-bin' "$WORKFLOW"
for suffix in chroot binary; do
  grep -Fqx "$SECURITY_SOURCE" "$ROOT/config/archives/mac-security.list.$suffix"
done
cmp "$ROOT/config/archives/mac-security.list.chroot" "$ROOT/config/archives/mac-security.list.binary"

echo "ISO build config keeps kernel, BIOS/UEFI boot, signed APT sources, and GRUB EFI/splash host tools."
