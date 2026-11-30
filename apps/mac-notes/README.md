# MAC Notes

MAC Notes is a native GTK4/libadwaita note-taking application for the Debian GNOME image.

## Features

- Multiple local notes with a selectable sidebar.
- Editable note titles and text.
- Autosaves after a short pause and saves again when the window closes.
- Confirms before deleting a note.
- Creates a note with the standard `Ctrl+N` (`<Primary>+N`) shortcut.
- Gives icon-only toolbar buttons explicit screen-reader labels.
- Stores notes under `~/.local/share/mac-os/notes.json`, using an atomic replace, a private data directory, and owner-only file permissions.
- No account, network service, telemetry, or cloud sync is required.

## Source validation

Run the storage unit tests with:

```bash
PYTHONPATH=. python3 -m unittest test_notes_storage.py -v
```

The full project validation also compiles the app and tests that the packaged app, storage module, desktop entry, and icon match their sources.

CI launches the GTK window under Xvfb/D-Bus and exercises Ctrl+N, title/body editing, debounce autosave, and private storage permissions. This GUI smoke test is not a substitute for live-GNOME visual, keyboard, and screen-reader validation. Do not mark the native UI as fully runtime-verified until the VM checklist has been completed.
