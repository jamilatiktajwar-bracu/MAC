# MAC OS Roadmap

## Phase 0 — Project foundation
- [x] Initialize documentation
- [x] Choose Debian 13 (Trixie) + GNOME/Wayland as first base
- [ ] Set name, logo, visual design system, and license
- [x] Establish initial repository and CI workflow

## Phase 1 — Bootable foundation
- [x] Configure Debian 13 (Trixie) live-build and CI ISO workflow
- [x] Configure explicit trixie-security APT sources for both build and live session; verify exact suite and apt signatures in CI
- [x] Use Debian Trixie's live-build `trixie-updates` source during package resolution
- [x] Package GNOME desktop, network manager, and core apps
- [x] Add PipeWire/WirePlumber audio services, common Wi-Fi firmware, Intel/AMD graphics firmware, and Intel SST/SOF audio firmware (hardware runtime validation remains pending)
- [x] Add build checksum and source manifest
- [x] Verify critical PipeWire/WirePlumber, Wi-Fi, graphics and audio firmware packages against the generated live root filesystem's dpkg database (new CI enforcement)
- [x] Add source consistency checks to CI
- [x] Add standalone ISO checksum and El Torito boot-catalog verifier
- [x] Add GNOME System Monitor, Calculator, Disk Utility, and extension preferences
- [x] Add MAC dconf defaults, wallpaper, and boot-theme assets
- [x] Add generated build hook for dconf compilation and Plymouth initramfs update
- [x] Complete successful CI ISO build (latest hardware-enabled build: run [#46338343083](https://github.com/jamilatiktajwar-bracu/MAC/actions/runs/46338343083), commit `0802265`, 2026-11-30; Debian Trixie live-build generated the amd64 hybrid ISO)
- [x] Verify latest completed Notes-enabled ISO SHA-256 and BIOS/UEFI El Torito entries in CI (1,806,630,912 bytes; SHA-256 `fb32d86f61251f4c53714c1ce8c15e8549ec882ef7e36d3a0e395891c9a4a5d0`; artifact ID `15353924285`; build log confirms Notes GTK/libadwaita, NetworkManager/wpa_supplicant, PCI/Mesa, Orca/AT-SPI/speech, PipeWire/WirePlumber, and common wireless/graphics/audio firmware packages are installed)
- [x] Add QEMU BIOS/UEFI launch helper and VM test matrix
- [x] Add QEMU QMP boot-menu Enter injection with a local protocol test
- [x] Add safe VirtualBox BIOS/EFI live-test launcher and mock command tests (DVD-only, no virtual disk)
- [ ] Complete QEMU live GNOME desktop boot in BIOS and UEFI (initial BIOS run stopped at ISOLINUX menu; QMP fix awaits next ISO build)
- [ ] Boot in VirtualBox (BIOS and UEFI)
- [ ] Verify networking, audio, display, and live-session stability (runtime hardware/VM tests still pending)

## Phase 2 — Desktop experience
- [x] MAC top-panel menu
- [x] Dock with app shortcuts and running indicators
- [x] App overview/search launcher with keyboard controls and Super+K hotkey
- [x] Dock placement follows primary-monitor changes
- [x] Original wallpaper and dark appearance defaults
- [ ] Validate menu, dock, launcher, MAC Notes and GNOME integration in VM
- [ ] Window management polish and desktop behavior
- [x] Native launcher adapts to smaller displays and monitor changes
- [x] Launcher search matches application names, descriptions, executable names and desktop IDs; rows have accessible names
- [x] MAC Desktop Settings installed-app picker supports expression-backed search
- [x] Native dock and launcher keyboard-focus styling
- [ ] Theme, icon, animation, and full accessibility pass
- [x] Native Dock respects GNOME global animation and GNOME 51+ reduced-motion preferences (static validation added; GNOME runtime verification pending)
- [x] Dock auto-hide starts hidden when enabled and only reveals in the primary monitor's bottom edge zone (static validation added; multi-monitor runtime verification pending)
- [x] Browser prototype window shortcuts (close, minimize, maximize)
- [x] Persistent Dock magnification preference in browser prototype
- [x] Native shell launcher shortcut and keyboard navigation/focus styling
- [x] Browser prototype Dock magnification control
- [x] Native dock magnification preference and panel-menu toggle
- [x] Native Dock auto-hide and editable favorites in MAC Desktop Settings
- [x] Native Settings favorites picker with installed-app list and accessible move-up/move-down ordering
- [x] Native Dock drag-reorder with accessible arrow-button fallback

## Phase 3 — System applications
- [x] Include Files, Web, Terminal, Settings, and Text Editor
- [x] Native MAC Desktop Settings preferences (libadwaita)
- [ ] Full GNOME Control Center branding/integration
- [x] Native dock magnification preference
- [x] Native dock auto-hide and favorites controls
- [x] Favorites picker supports installed-app selection and accessible move-up/move-down ordering
- [x] Native dock drag-reorder with accessible arrow-button fallback
- [ ] Software center/package-manager UX
- [x] Include GNOME System Monitor in the native image
- [x] Add first-party MAC Notes GTK4/libadwaita app with multiple notes, local atomic autosave, delete confirmation, accessible list/editor labels, and Ctrl+N
- [x] Exercise Notes GTK window, Ctrl+N, title/body editing, debounce autosave, and private storage in CI under Xvfb
- [ ] Verify Notes keyboard and Orca screen-reader behavior in live GNOME VM

## Phase 4 — Installer and release
- [ ] Installer and disk partition flow
- [ ] Live USB instructions and validation
- [ ] Hardware compatibility testing
- [ ] Updates, recovery, and rollback strategy
- [ ] Release notes, checksums, and supported-hardware list

## Phase 5 — Original differentiators
- [ ] Optional integrated assistant
- [ ] Unified search
- [ ] Privacy/security controls
- [ ] Original application APIs and ecosystem

## Architecture decision
Use an established Linux kernel and distribution for the first usable release. Build the shell and design language above it. A custom kernel is a later exploration only if there is a technical need.

## Prototype milestones
- [x] v0.1 — basic browser desktop
- [x] v0.2 — boot/lock flow and quick panels
- [x] v0.3 — launcher and quick-panel polish
- [x] v0.4 — Notes autosave, dark mode persistence, simulated file/terminal behavior
- [x] v0.5 — Debian/GNOME architecture and reversible extension
- [x] v0.5.1 — MAC menu, dock and launcher scaffold
- [x] v0.5.2 — icon dock, running indicators and keyboard controls
- [x] v0.6-dev — branding assets, live-session defaults, native dock polish and CI source checks
- [ ] v0.6 — successful ISO build and VM smoke test
- [x] v0.7-dev — browser window shortcuts and persistent Dock preferences; responsive native launcher, keyboard-focus styling, and GSettings-backed native Dock magnification
- [ ] v0.7 — usability, accessibility, and native-shell integration validation
- [x] v0.8-dev — native MAC Desktop Settings, dock auto-hide/favorites, Files shortcuts, and QEMU firmware test tooling
- [ ] v0.8 — successful ISO build plus BIOS/UEFI VM boot and desktop validation
