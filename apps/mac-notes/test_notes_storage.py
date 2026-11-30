import json
import os
import tempfile
import unittest
from pathlib import Path

from notes_storage import default_notes, load_notes, save_notes


class NotesStorageTests(unittest.TestCase):
    def setUp(self):
        self.temp_dir = tempfile.TemporaryDirectory()
        self.path = Path(self.temp_dir.name) / "nested" / "notes.json"

    def tearDown(self):
        self.temp_dir.cleanup()

    def test_missing_file_returns_welcome_note(self):
        notes = load_notes(self.path)
        self.assertEqual(len(notes), 1)
        self.assertEqual(notes[0]["id"], "welcome")
        self.assertIn("saved locally", notes[0]["body"])

    def test_round_trip_preserves_multiple_unicode_notes(self):
        expected = [
            {"id": "note-1", "title": "Project plan", "body": "MAC OS\nবাংলা notes"},
            {"id": "note-2", "title": "Untitled", "body": "Line one\nLine two"},
        ]
        save_notes(self.path, expected)
        self.assertEqual(load_notes(self.path), expected)

    def test_malformed_json_returns_safe_default(self):
        self.path.parent.mkdir(parents=True)
        self.path.write_text("{ broken", encoding="utf-8")
        self.assertEqual(load_notes(self.path), default_notes())

    def test_invalid_rows_are_discarded_and_empty_titles_are_normalised(self):
        self.path.parent.mkdir(parents=True)
        self.path.write_text(
            json.dumps([
                None,
                {"id": "one", "title": "   ", "body": 7},
                {"id": "two", "title": "Keep", "body": "Text"},
            ]),
            encoding="utf-8",
        )
        self.assertEqual(
            load_notes(self.path),
            [
                {"id": "one", "title": "Untitled", "body": ""},
                {"id": "two", "title": "Keep", "body": "Text"},
            ],
        )

    @unittest.skipUnless(os.name == "posix", "POSIX file mode check")
    def test_saved_notes_are_private(self):
        save_notes(self.path, [{"id": "private", "title": "Secret", "body": "Local"}])
        self.assertEqual(self.path.stat().st_mode & 0o777, 0o600)
        self.assertEqual(self.path.parent.stat().st_mode & 0o777, 0o700)

    def test_empty_note_list_recovers_with_a_welcome_note(self):
        save_notes(self.path, [])
        self.assertEqual(load_notes(self.path), default_notes())


if __name__ == "__main__":
    unittest.main()
