# MAC OS — Disposable VM validation

## Goal

Boot the live ISO and test the MAC wallpaper/defaults, GNOME extension, top-panel menu, dock, app launcher, and safe disable/rollback. This checklist is not a report of successful tests.

## VM

Use the same ISO for two separate virtual machines: one configured for legacy BIOS and one configured for UEFI/EFI. Do not treat a successful checksum as proof that either firmware mode boots.

- 2 CPU cores, 4 GB RAM (6 GB recommended)
- 30 GB virtual disk
- EFI or BIOS mode
- Take a snapshot before testing
- Test GNOME Wayland; record GNOME Shell version

## Before boot

Download ISO from GitHub Actions and verify the provided checksum:

```bash
sha256sum -c MAC-OS-amd64.iso.sha256
```

## Checklist

- [ ] ISO boots in BIOS and/or UEFI
- [ ] Live GNOME session opens; network works
- [ ] MAC wallpaper and dark appearance defaults are applied
- [ ] Plymouth splash is visible (custom theme may need initramfs integration)
- [ ] MAC extension is installed and auto-enabled; if not, enable manually
- [ ] `⌘ MAC` panel menu is visible
- [ ] Panel menu opens and its options work
- [ ] Dock appears centered on primary monitor, near bottom
- [ ] Files, Web, Text Editor, Settings, Terminal icons show
- [ ] Dock favorites launch the expected apps
- [ ] MAC Desktop Settings opens from the application grid and panel menu
- [ ] MAC Notes appears in the application grid and opens without GTK/libadwaita warnings
- [ ] Create two notes, rename them, and verify the sidebar selection switches between them
- [ ] Edit note title/body, wait for autosave, close Notes, reopen it, and confirm content persists
- [ ] Delete a note and confirm the destructive action requires confirmation
- [ ] Confirm notes are stored under `~/.local/share/mac-os/notes.json` with user-only file permissions
- [ ] With auto-hide enabled before login, the Dock starts hidden and reveals when the pointer enters the primary monitor's bottom edge zone
- [ ] With two monitors, moving to the secondary monitor's bottom edge does not reveal the primary Dock
- [ ] Dock auto-hide reveals on pointer approach and hides away from the bottom edge
- [ ] With system animations disabled, Dock fade transitions and magnification stop; restore animations and confirm normal behavior
- [ ] On GNOME 51+, enable reduced motion and confirm Dock transitions and magnification remain disabled
- [ ] Dock auto-hide setting persists after logout/login
- [ ] Favorite application IDs can be edited and saved in MAC Desktop Settings
- [ ] Installed-app dropdown supports searching by application name and returns the selected desktop ID correctly
- [ ] Favorites can be reordered by dragging rows and by the accessible Up/Down buttons
- [ ] Saved drag-and-drop order appears in the Dock immediately and persists after logout/login
- [ ] Updated favorites appear in the Dock without restarting GNOME Shell
- [ ] Restore default favorites works
- [ ] MAC menu opens Home and Downloads in Files
- [ ] Running favorites display indicators
- [ ] App-grid button opens launcher
- [ ] Launcher search filters apps and shows empty state
- [ ] Up/Down/Home/End/Enter/Escape keyboard behavior works
- [ ] Dock and launcher can be reached and activated using keyboard only
- [ ] Screen reader announces meaningful names for Dock controls, Notes list and rows, title field, note body editor, and New/Delete buttons
- [ ] Orca screen reader starts from Settings → Accessibility and reads the Notes list, title field, body editor, and New/Delete buttons
- [ ] Launcher rows click to launch and dismiss
- [ ] Dock repositioning reacts to monitor changes
- [ ] Extension disable removes MAC panel/dock/launcher cleanly
- [ ] Re-enable works
- [ ] No shell errors in journal
- [ ] Logout/login behaves normally

## Diagnostics

Run the non-invasive collector from the live desktop. It records boot mode, OS/GNOME version, extension state, Notes storage permissions, audio/network/graphics status, firmware errors, suspend capabilities, and recent warnings. The image includes `pciutils` and `mesa-utils` for PCI device (`lspci`) and OpenGL renderer (`glxinfo`) inspection. It does not perform destructive or interactive tests.

```bash
mac-diagnostics
# Optional explicit output path:
mac-diagnostics "$HOME/mac-os-live-diagnostics.txt"
```

Review the report before sharing because diagnostic logs can contain local device and account details. Use the manual checklist below for visual, keyboard, sound, microphone, and suspend/resume tests.

```bash
gnome-shell --version
gnome-extensions list
gnome-extensions info mac-shell@macos-project
dconf read /org/gnome/shell/enabled-extensions
journalctl --user -b | grep -i -E 'gnome-shell|mac-shell'
```

## Rollback

```bash
gnome-extensions disable mac-shell@macos-project
rm -r ~/.local/share/gnome-shell/extensions/mac-shell@macos-project
```

Keep GNOME's stock panel/compositor intact during this prototype stage. Do not install to real hardware; no installer, partition safeguards, or recovery tooling exists yet.
## Native MAC preferences and Dock checks

The live image includes libadwaita runtime packages for the MAC Desktop Settings preferences. Open it from the MAC panel menu or the application grid. Configure auto-hide and favorites, save, and confirm the Dock updates immediately. Confirm settings persist after logout/login.

## QEMU firmware tests

Install QEMU and (for UEFI) OVMF. The launcher adds an Intel HDA sound controller with duplex audio (speaker + microphone) and uses the PulseAudio-compatible backend by default. Override `QEMU_AUDIO_BACKEND` with `pipewire` or `alsa` when that is the backend available on the host:

```bash
sudo apt install qemu-system-x86 ovmf
bash scripts/run-vm.sh MAC-OS-amd64.iso bios
bash scripts/run-vm.sh MAC-OS-amd64.iso uefi
QEMU_AUDIO_BACKEND=pipewire bash scripts/run-vm.sh MAC-OS-amd64.iso bios  # optional PipeWire backend
QEMU_AUDIO_BACKEND=alsa bash scripts/run-vm.sh MAC-OS-amd64.iso bios      # optional ALSA backend
```

The ISO workflow also runs a graphical QEMU smoke test for BIOS and UEFI/OVMF, captures screenshots, and checks OCR for both the MAC panel branding and GNOME `Activities` marker (to avoid treating a MAC-only splash screen as the desktop). Download the `MAC-QEMU-live-boot-evidence` artifact from the same Actions run and review both screenshots and logs. This CI check is a useful boot regression signal, not a substitute for a human review of the full desktop, Notes editing, accessibility, audio, or suspend/resume. For interactive local testing, confirm the VM reaches the live GNOME desktop, then complete the checklist above. The launcher script uses 4 GB RAM, 2 virtual CPUs, a virtio display/network adapter, and boots from the ISO. Close the QEMU window to stop the VM.

## VirtualBox firmware tests

The repository includes a safe `VBoxManage` launcher. It creates a disposable VM without a virtual hard disk, attaches the ISO as a read-only DVD, configures NAT, 4 GB RAM and 2 CPUs, then starts its GUI. Run it once per firmware mode:

```bash
bash scripts/run-virtualbox-smoke.sh MAC-OS-amd64.iso bios
bash scripts/run-virtualbox-smoke.sh MAC-OS-amd64.iso uefi
```

The helper refuses to reuse an existing VM name and leaves successfully started VMs registered for manual testing. You can also configure both VMs manually:
- BIOS VM: System → Motherboard → disable EFI.
- UEFI VM: System → Motherboard → enable EFI.
- Assign at least 4 GB RAM and 2 CPUs; attach the ISO as an optical disk.
- Start each VM independently and record whether the live desktop appears.
- Do not install to the virtual hard disk; this milestone tests live boot only.

Record the host OS, QEMU/VirtualBox version, firmware mode, ISO SHA-256, boot result, and any shell errors for each run.


## Hardware and live-session validation

Run these checks in both QEMU and VirtualBox where the virtual hardware supports them. Record each result as Pass, Fail, or Not tested; include the VM configuration and logs.

- [ ] Audio: confirm PipeWire/WirePlumber are active, the virtual sound device is detected, select the output sink, and play a local test sound.
- [ ] Microphone: confirm input device detection and a short recording/playback test (if virtual input is configured).
- [ ] Wi-Fi/network: confirm NetworkManager sees the configured virtual network adapter, obtains an address, and can reach a known HTTPS endpoint. A virtual Ethernet adapter does not validate physical Wi-Fi chipset support.
- [ ] On physical hardware, verify the installed Intel/Broadcom/Atheros/Realtek/MediaTek Wi-Fi firmware matches the chipset and loads without firmware errors.
- [ ] Confirm Intel/AMD GPU firmware loads and test the expected graphics driver; firmware presence alone does not prove acceleration works.
- [ ] Confirm Intel SST/SOF firmware is loaded on systems that use those audio DSPs; unsupported chipsets should be recorded explicitly.
- [ ] Display: test the default resolution, resizing/full-screen, multi-resolution changes, and GNOME Wayland session stability.
- [ ] Suspend/resume: attempt suspend and resume, then verify display, audio, network, keyboard, and pointer recover. Mark unsupported hypervisor behavior as Not supported rather than Passed.
- [ ] Accessibility: navigate Settings, launcher, and Dock using keyboard only; verify screen-reader labels and focus visibility.
- [ ] Stability: inspect `journalctl --user -b` and `journalctl -b` for repeated GNOME Shell, NetworkManager, audio, or kernel errors.

Suggested diagnostics:

```bash
nmcli device status
journalctl -k -b | grep -i firmware
apt-cache policy
apt-get update
wpctl status
pactl info
pactl list short sinks
pactl list short sources
speaker-test -t sine -f 440 -l 1
arecord -d 5 -f cd /tmp/mac-mic-test.wav
loginctl session-status
journalctl --user -b -p warning
journalctl -b -p warning
```

A VM's emulated Ethernet adapter is not a substitute for testing a real Wi-Fi chipset. Suspend support also varies by hypervisor and host OS.
