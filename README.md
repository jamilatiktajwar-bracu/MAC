# MAC OS

A macOS-inspired desktop project with original branding and implementation, initially based on Debian/Linux.

> This is not Apple's macOS and contains no proprietary Apple code or assets.

## Current status

Browser prototype v0.7-dev, experimental GNOME Shell v0.8-dev features, and a Debian live-ISO build pipeline. The latest completed Notes-enabled Debian 13 (Trixie) amd64 build is commit `b185489` (run [#46364156466](https://github.com/jamilatiktajwar-bracu/MAC/actions/runs/46364156466)); CI verified SHA-256 `bc65e4707c0e3e74d5ae867ae806ba95a7801b2a9c01bf2eaad5d523deaa311d`, ISO size 1,804,861,440 bytes, and BIOS/UEFI El Torito entries. The live filesystem package check confirmed the GTK4/Python runtime for Notes plus PipeWire/WirePlumber and common Wi-Fi/graphics/audio firmware packages. A dependent QEMU BIOS/UEFI graphical boot job is currently testing that exact artifact; screenshots/OCR/logs are not yet available. Newer source changes add stricter QEMU screenshot validation, wider live-rootfs dependency checks, Orca/AT-SPI support, and expanded Notes accessibility; their ISO build is queued. VirtualBox and physical-hardware testing remain outstanding; this is not yet a release-ready OS.

## Browser prototype

Open `index.html` in a modern browser or run:

```bash
python3 -m http.server 8000
```

Then visit http://localhost:8000. The web demo includes boot/lock flow, menu bar, control center, notifications, desktop icons, launcher, dock, draggable demo windows, Settings, Notes, Files, Browser, Terminal, and About. Dock magnification preference persists across reloads; window close/minimize/maximize shortcuts are available. Controls are simulated; they do not control real hardware. Window shortcuts: `Ctrl/⌘+W` closes the front window, `Ctrl/⌘+M` minimizes it, and `Ctrl/⌘+Alt+F` toggles maximize. Dock magnification can be enabled in Settings and is remembered locally. Reduced-motion preferences are respected for dock animation.

## Native experiment

The initial native target is Debian 13 (Trixie) + GNOME/Wayland. MAC is currently an extension layered on GNOME—not a new kernel, compositor, or standalone OS. The native launcher adapts to smaller displays and monitor changes, with keyboard focus indicators. Native MAC Desktop Settings now exposes dock auto-hide, magnification, and editable favorites with drag-and-drop plus keyboard reordering; the panel menu also provides Home and Downloads shortcuts. The live image explicitly packages the libadwaita runtime required by the preferences UI, a native MAC Notes application with local multi-note autosave, a PipeWire/WirePlumber audio stack, common Intel/Broadcom/Atheros/Realtek/MediaTek wireless firmware, Intel/AMD graphics firmware, and Intel SST/SOF audio firmware. Native Notes persistence has unit coverage; its GTK UI still requires GNOME runtime testing. Hardware compatibility still requires real-device testing.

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
- [Latest completed Notes-enabled ISO build and artifact](https://github.com/jamilatiktajwar-bracu/MAC/actions/runs/46364156466)

## Development principles

1. Establish a bootable Linux base.
2. Build a distinctive, maintainable shell and design system.
3. Prioritize accessibility, privacy, security, and performance.
4. Validate changes in disposable VMs before wider testing.

License remains to be chosen.