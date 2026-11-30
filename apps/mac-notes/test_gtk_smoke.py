#!/usr/bin/python3
"""Exercise the native MAC Notes GTK window and autosave under a virtual display."""

from __future__ import annotations

import importlib.util
import os
import tempfile
import traceback
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
APP_PATH = ROOT / "apps" / "mac-notes" / "mac-notes.py"

with tempfile.TemporaryDirectory(prefix="mac-notes-gtk-smoke-") as temp_home:
    home = Path(temp_home)
    os.environ["HOME"] = str(home)
    os.environ["XDG_DATA_HOME"] = str(home / ".local" / "share")
    os.environ["GSETTINGS_BACKEND"] = "memory"

    spec = importlib.util.spec_from_file_location("mac_notes_app", APP_PATH)
    if spec is None or spec.loader is None:
        raise SystemExit("Could not load MAC Notes application module.")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)

    app = module.MacNotesApplication()
    from gi.repository import GLib

    failures: list[str] = []

    def fail(error: Exception) -> bool:
        failures.append(str(error))
        traceback.print_exc()
        app.quit()
        return GLib.SOURCE_REMOVE

    def verify_autosave() -> bool:
        try:
            saved = module.load_notes(app._notes_path)
            if not saved or saved[0]["title"] != "GTK smoke-test note":
                raise RuntimeError(f"New note title was not autosaved: {saved!r}")
            if saved[0]["body"] != "Autosave through the GTK event loop.":
                raise RuntimeError(f"New note body was not autosaved: {saved!r}")
            if app._notes_path.stat().st_mode & 0o777 != 0o600:
                raise RuntimeError("Notes JSON file is not private (expected mode 0600).")
            if app._notes_path.parent.stat().st_mode & 0o777 != 0o700:
                raise RuntimeError("Notes directory is not private (expected mode 0700).")
            if app._status_label.get_text() != "Saved":
                raise RuntimeError(f"Unexpected Notes save status: {app._status_label.get_text()!r}")
            print("MAC Notes GTK smoke test passed: window, Ctrl+N action, title/body edit, debounce autosave and private storage.")
            app.quit()
        except Exception as error:
            return fail(error)
        return GLib.SOURCE_REMOVE

    def exercise_window() -> bool:
        try:
            if app._window is None or app._title_entry is None or app._text_buffer is None:
                raise RuntimeError("MAC Notes did not create its GTK window and editor.")
            if app._list_box is None or app._status_label is None:
                raise RuntimeError("MAC Notes did not create its accessible list/status UI.")

            accelerators = app.get_accels_for_action("app.new-note")
            if not any(accel in {"<Primary>n", "<Control>n"} for accel in accelerators):
                raise RuntimeError(f"Ctrl+N accelerator was not registered: {accelerators!r}")

            action = app.lookup_action("new-note")
            if action is None:
                raise RuntimeError("The New Note application action is missing.")
            action.activate(None)
            app._title_entry.set_text("GTK smoke-test note")
            app._text_buffer.set_text("Autosave through the GTK event loop.")
            GLib.timeout_add(900, verify_autosave)
        except Exception as error:
            return fail(error)
        return GLib.SOURCE_REMOVE

    def enforce_deadline() -> bool:
        return fail(TimeoutError("MAC Notes GTK smoke test exceeded 15 seconds."))

    GLib.timeout_add(250, exercise_window)
    GLib.timeout_add_seconds(15, enforce_deadline)
    exit_code = app.run(["mac-notes-gtk-smoke"])
    if failures:
        raise SystemExit("MAC Notes GTK smoke test failed: " + "; ".join(failures))
    if exit_code != 0:
        raise SystemExit(exit_code)
