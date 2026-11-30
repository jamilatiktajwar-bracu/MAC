# MAC OS

A macOS-inspired desktop project with original branding and implementation, initially based on Debian/Linux.

> This is not Apple's macOS and contains no proprietary Apple code or assets.

## Current status

Browser prototype v0.7-dev, experimental GNOME Shell v0.8-dev features, and a Debian live-ISO build pipeline. The latest completed Notes-enabled Debian 13 (Trixie) amd64 ISO is commit `4e21762` (run [#46367516849](https://github.com/jamilatiktajwar-bracu/MAC/actions/runs/46367516849)); CI verified SHA-256 `fb32d86f61251f4c53714c1ce8c15e8549ec882ef7e36d3a0e395891c9a4a5d0`, size 1,806,630,912 bytes, BIOS/UEFI El Torito entries, and installed Notes/GTK, libadwaita, NetworkManager/wpa_supplicant, PCI/Mesa diagnostics, Orca/AT-SPI/speech-dispatcher, PipeWire/WirePlumber, and common Wi-Fi/graphics/audio firmware packages. The QEMU retry sent Enter through QMP but the screenshot showed `Display output is not active.` after the guest transition; BIOS did not reach a visible desktop and UEFI was not attempted. Source commit `0412d85` switches the CI guest display to standard VGA and windowed GTK/zoom-to-fit. Validation run [#46448707771](https://github.com/jamilatiktajwar-bracu/MAC/actions/runs/46448707771) passed, including QEMU/QMP, VirtualBox helper, and GTK Notes autosave smoke tests; its new ISO build [#46448707586](https://github.com/jamilatiktajwar-bracu/MAC/actions/runs/46448707586) is in progress. VirtualBox guest boot, live-GNOME screen-reader behavior, and physical hardware remain unverified. This is not a release-ready OS.

## Browser prototype

Open `index.html` in a modern browser or run:

```bash
python3 -m http.server 8000
```

Then visit http://localhost:8000. The web demo includes boot/lock flow, menu bar, control center, notifications, desktop icons, launcher, dock, draggable demo windows, Settings, Notes, Files, Browser, Terminal, and About. Dock magnification preference persists across reloads; window close/minimize/maximize shortcuts are available. Controls are simulated; they do not control real hardware. Window shortcuts: `Ctrl/⌘+W` closes the front window, `Ctrl/⌘+M` minimizes it, and `Ctrl/⌘+Alt+F` toggles maximize. Dock magnification can be enabled in Settings and is remembered locally. Reduced-motion preferences are respected for dock animation.

## Native experiment

The initial native target is Debian 13 (Trixie) + GNOME/Wayland. MAC is currently an extension layered on GNOME—not a new kernel, compositor, or standalone OS. The native launcher adapts to smaller displays and monitor changes, with keyboard focus indicators. Native MAC Desktop Settings now exposes dock auto-hide, magnification, and editable favorites with drag-and-drop plus keyboard reordering; the panel menu also provides Home and Downloads shortcuts. The live image explicitly packages the libadwaita runtime required by the preferences UI, a native MAC Notes application with local multi-note autosave, a PipeWire/WirePlumber audio stack, common Intel/Broadcom/Atheros/Realtek/MediaTek wireless firmware, Intel/AMD graphics firmware, and Intel SST/SOF audio firmware. Native Notes storage has six passing unit tests and its GTK window/autosave passes a CI smoke test under Xvfb; interaction and screen-reader behavior in the actual live GNOME session still require VM testing. Hardware compatibility still requires real-device testing.

- [Visual design system](docs/DESIGN-SYSTEM.md)
- [Architecture](docs/ARCHITECTURE.md)
- [GNOME Control Center integration strategy](docs/GNOME-CONTROL-CENTER-INTEGRATION.md)
- [Shell features and testing](shell/README.md)
- [QEMU BIOS/UEFI launcher](scripts/run-vm.sh)
- [VirtualBox BIOS/UEFI live-test launcher](scripts/run-virtualbox-smoke.sh)
- [Automated QEMU graphical boot smoke test](scripts/run-qemu-smoke.sh)
- [ISO build guide](docs/BOOTABLE-ISO.md)
- [VM test checklist](docs/SHELL-VM-TEST.md)
- [Live-session diagnostics collector](scripts/collect-live-diagnostics.sh) (also installed as `mac-diagnostics` in the image)
- [Roadmap](docs/ROADMAP.md)
- [Native MAC Notes source and storage tests](apps/mac-notes/README.md)
- [Latest completed Notes-enabled ISO build and artifact](https://github.com/jamilatiktajwar-bracu/MAC/actions/runs/46367516849)

## Development principles

1. Establish a bootable Linux base.
2. Build a distinctive, maintainable shell and design system.
3. Prioritize accessibility, privacy, security, and performance.
4. Validate changes in disposable VMs before wider testing.

License remains to be chosen.