# MAC OS — VM test result record

Use one copy of this template per ISO build. Do not mark a test as Pass without a visible result or attached log/screenshot.

## Build identity

| Field | Value |
|---|---|
| ISO filename | `MAC-OS-amd64.iso` |
| SHA-256 | `bc65e4707c0e3e74d5ae867ae806ba95a7801b2a9c01bf2eaad5d523deaa311d` |
| Git commit | `b185489a00d3ca1f627ac1d32f20dca2e0bc01ea` |
| Build Actions run | [#46364156466](https://github.com/jamilatiktajwar-bracu/MAC/actions/runs/46364156466) |
| Test date (UTC) | |
| Host OS / version | |
| QEMU version | |
| VirtualBox version | |
| GNOME Shell version (guest) | |
| ISO artifact URL / Actions run | [MAC-OS-live-amd64](https://github.com/jamilatiktajwar-bracu/MAC/actions/runs/46364156466/artifacts/15351593429) |
| ISO artifact expiry date | 2026-12-07 |
| ISO size | 1,804,861,440 bytes |

## Firmware and live boot

| Hypervisor | Firmware | Result (Pass / Fail / Not tested) | Evidence / notes |
|---|---|---|---|
| QEMU | BIOS | Fail | Run [#46367516849](https://github.com/jamilatiktajwar-bracu/MAC/actions/runs/46367516849) sent Enter successfully through QMP, but the screenshot showed QEMU's `Display output is not active.` placeholder after the guest transition. The live desktop was not visible; this is a display-capture/guest-output failure, not confirmation of a kernel crash. Evidence: [QEMU logs/screenshots](https://github.com/jamilatiktajwar-bracu/MAC/actions/runs/46367516849/artifacts/15354538842). Earlier boot-menu interaction failure: [run #46364156466](https://github.com/jamilatiktajwar-bracu/MAC/actions/runs/46364156466). |
| QEMU | UEFI / OVMF | Not tested | BIOS did not reach a visible desktop, so the workflow did not proceed to UEFI. The next retry uses standard VGA and windowed GTK. |
| VirtualBox | BIOS | Not tested | |
| VirtualBox | UEFI / EFI | Not tested | |

A successful El Torito catalog check confirms that boot entries exist in the image. It does not prove that firmware can boot the image or reach the desktop. The QEMU workflow must complete and its screenshot/OCR evidence must be reviewed before updating rows; a boot-menu interaction failure must be recorded separately from a guest kernel/desktop failure. Even a successful QEMU smoke test does not validate VirtualBox.

## Desktop and device checks

| Check | Result (Pass / Fail / Not tested / Not supported) | Evidence / notes |
|---|---|---|
| Live GNOME session reaches desktop | Not tested | |
| MAC wallpaper and appearance defaults | Not tested | |
| MAC panel menu and shortcuts | Not tested | |
| Dock layout, app launch, running indicators | Not tested | |
| Dock auto-hide and persistence | Not tested | |
| Favorites add/remove/save/reload | Not tested | |
| Favorites drag-and-drop reorder | Not tested | |
| Favorites keyboard Up/Down reorder | Not tested | |
| Launcher search and keyboard navigation | Not tested | |
| Files, Web, Settings, Terminal, Text Editor | Not tested | |
| Native MAC Notes launch, multi-note editing and autosave | Not tested | |
| MAC Notes Ctrl+N shortcut | Not tested | |
| MAC Notes New/Delete screen-reader labels | Not tested | |
| MAC Notes delete confirmation and local file permissions | Not tested | |
| Files Home/Downloads menu shortcuts | Not tested | |
| Native MAC Desktop Settings opens and saves preferences | Not tested | |
| PipeWire / WirePlumber session services | Not tested | |
| Audio output | Not tested | |
| Microphone input | Not tested | |
| NetworkManager / virtual Ethernet | Not tested | |
| Physical Wi-Fi firmware / chipset | Not tested | |
| Intel / AMD graphics firmware and driver | Not tested | |
| Intel SST / SOF audio firmware (where applicable) | Not tested | |
| Display resize / fullscreen / resolution | Not tested | |
| Suspend / resume | Not tested | |
| Keyboard-only accessibility / screen reader | Not tested | |
| GNOME Shell and system logs clean | Not tested | |

A virtual Ethernet NIC does not validate physical Wi-Fi compatibility. Record unsupported hypervisor features as Not supported rather than Pass.

## Evidence to attach

- Screenshot of the live desktop after boot, with hypervisor and firmware mode identified.
- For automated QEMU runs, attach the same build run's `MAC-QEMU-live-boot-evidence` artifact (BIOS/UEFI screenshots, OCR reports, and QEMU logs).
- Output of `sha256sum -c MAC-OS-amd64.iso.sha256`.
- `gnome-shell --version` and `gnome-extensions info mac-shell@macos-project`.
- `nmcli device status`, `wpctl status`, and relevant warning/error excerpts from `journalctl`.
- For failures, include the exact steps, VM settings, and the smallest useful log excerpt.

## Release decision

- [ ] BIOS boot verified
- [ ] UEFI boot verified
- [ ] At least one complete live desktop session verified
- [ ] Audio, network, display, accessibility and suspend results reviewed
- [ ] Known limitations and failed tests documented

Do not announce a bootable release while any required firmware boot or live-session test remains unverified.
