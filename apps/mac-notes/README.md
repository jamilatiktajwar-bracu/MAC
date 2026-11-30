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

The application still requires a live GNOME session for visual and accessibility testing. Do not mark the native UI as runtime-verified until the VM checklist has been completed.
