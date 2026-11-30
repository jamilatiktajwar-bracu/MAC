"""Small, atomic JSON persistence helpers for MAC Notes."""

from __future__ import annotations

import json
import os
import tempfile
import uuid
from pathlib import Path
from typing import Any


def default_notes() -> list[dict[str, str]]:
    return [
        {
            "id": "welcome",
            "title": "Welcome to MAC Notes",
            "body": (
                "Your notes are saved locally on this device.\n\n"
                "Create a note with the + button. Changes autosave shortly "
                "after you stop typing."
            ),
        }
    ]


def _normalise_notes(payload: Any) -> list[dict[str, str]]:
    if not isinstance(payload, list):
        return default_notes()

    notes: list[dict[str, str]] = []
    seen_ids: set[str] = set()
    for item in payload:
        if not isinstance(item, dict):
            continue
        note_id = item.get("id")
        if not isinstance(note_id, str) or not note_id or note_id in seen_ids:
            note_id = uuid.uuid4().hex
        title = item.get("title")
        body = item.get("body")
        notes.append(
            {
                "id": note_id,
                "title": title.strip() if isinstance(title, str) and title.strip() else "Untitled",
                "body": body if isinstance(body, str) else "",
            }
        )
        seen_ids.add(note_id)

    return notes or default_notes()


def load_notes(path: str | Path) -> list[dict[str, str]]:
    """Load validated notes; return a safe welcome note if absent or invalid."""
    notes_path = Path(path)
    try:
        with notes_path.open("r", encoding="utf-8") as stream:
            payload = json.load(stream)
    except (OSError, UnicodeError, json.JSONDecodeError):
        return default_notes()
    return _normalise_notes(payload)


def save_notes(path: str | Path, notes: list[dict[str, str]]) -> None:
    """Atomically save a validated note list with user-only file permissions."""
    notes_path = Path(path)
    notes_path.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    try:
        os.chmod(notes_path.parent, 0o700)
    except OSError:
        pass

    payload = _normalise_notes(notes)
    descriptor, temporary_name = tempfile.mkstemp(
        prefix=".mac-notes-",
        suffix=".tmp",
        dir=str(notes_path.parent),
        text=True,
    )
    temporary_path = Path(temporary_name)
    try:
        os.fchmod(descriptor, 0o600)
        with os.fdopen(descriptor, "w", encoding="utf-8") as stream:
            json.dump(payload, stream, ensure_ascii=False, indent=2)
            stream.write("\n")
            stream.flush()
            os.fsync(stream.fileno())
        os.replace(temporary_path, notes_path)
        os.chmod(notes_path, 0o600)
    except Exception:
        try:
            os.close(descriptor)
        except OSError:
            pass
        temporary_path.unlink(missing_ok=True)
        raise
