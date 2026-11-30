#!/usr/bin/python3
"""Native MAC Notes application for the GNOME desktop."""

from __future__ import annotations

import sys
import uuid
from pathlib import Path

import gi

gi.require_version("Gtk", "4.0")
gi.require_version("Adw", "1")
from gi.repository import Adw, Gio, GLib, Gtk, Pango

# The installed app uses /usr/lib/mac-os-notes; source-tree execution uses
# this directory so the app can also be tried before building an ISO.
_NOTES_LIBRARY = Path("/usr/lib/mac-os-notes")
if _NOTES_LIBRARY.is_dir():
    sys.path.insert(0, str(_NOTES_LIBRARY))
else:
    sys.path.insert(0, str(Path(__file__).resolve().parent))

from notes_storage import default_notes, load_notes, save_notes


class MacNotesApplication(Adw.Application):
    def __init__(self) -> None:
        super().__init__(
            application_id="org.mac.Notes",
            flags=Gio.ApplicationFlags.FLAGS_NONE,
        )
        self._notes_path = Path(GLib.get_user_data_dir()) / "mac-os" / "notes.json"
        self._notes: list[dict[str, str]] = []
        self._current_note_id: str | None = None
        self._save_timeout_id = 0
        self._loading_note = False
        self._window: Adw.ApplicationWindow | None = None
        self._list_box: Gtk.ListBox | None = None
        self._title_entry: Gtk.Entry | None = None
        self._text_buffer: Gtk.TextBuffer | None = None
        self._status_label: Gtk.Label | None = None

        new_note_action = Gio.SimpleAction.new("new-note", None)
        new_note_action.connect("activate", self._on_new_note_action)
        self.add_action(new_note_action)
        self.set_accels_for_action("app.new-note", ["<Primary>n"])

    def do_activate(self) -> None:
        if self._window is not None:
            self._window.present()
            return

        self._notes = load_notes(self._notes_path)
        self._current_note_id = self._notes[0]["id"]
        self._build_window()
        self._refresh_sidebar()
        self._load_note(self._current_note_id)
        self._window.present()

    def _build_window(self) -> None:
        self._window = Adw.ApplicationWindow(application=self)
        self._window.set_title("MAC Notes")
        self._window.set_default_size(900, 640)
        self._window.connect("close-request", self._on_close_request)

        header = Adw.HeaderBar()
        header.set_title_widget(Gtk.Label(label="MAC Notes", css_classes=["title"]))
        new_button = Gtk.Button.new_from_icon_name("list-add-symbolic")
        new_button.set_tooltip_text("Create a new note (Ctrl+N)")
        new_button.update_property(
            [Gtk.AccessibleProperty.LABEL], ["Create a new note"]
        )
        new_button.set_action_name("app.new-note")
        header.pack_start(new_button)

        self._delete_button = Gtk.Button.new_from_icon_name("user-trash-symbolic")
        self._delete_button.set_tooltip_text("Delete selected note")
        self._delete_button.update_property(
            [Gtk.AccessibleProperty.LABEL], ["Delete selected note"]
        )
        self._delete_button.connect("clicked", lambda _button: self._confirm_delete())
        header.pack_end(self._delete_button)

        root = Gtk.Paned(orientation=Gtk.Orientation.HORIZONTAL)
        root.set_position(250)
        root.set_resize_start_child(False)
        root.set_shrink_start_child(False)

        sidebar = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        sidebar.set_size_request(220, -1)
        sidebar.set_margin_top(12)
        sidebar.set_margin_bottom(12)
        sidebar.set_margin_start(12)
        sidebar.set_margin_end(8)
        sidebar.add_css_class("sidebar")

        heading = Gtk.Label(label="Notes", xalign=0)
        heading.add_css_class("heading")
        heading.set_margin_start(8)
        heading.set_margin_bottom(4)
        sidebar.append(heading)

        self._list_box = Gtk.ListBox()
        self._list_box.update_property(
            [Gtk.AccessibleProperty.LABEL], ["Notes list"]
        )
        self._list_box.set_selection_mode(Gtk.SelectionMode.SINGLE)
        self._list_box.add_css_class("navigation-sidebar")
        self._list_box.connect("row-selected", self._on_note_selected)

        sidebar_scroll = Gtk.ScrolledWindow()
        sidebar_scroll.set_policy(Gtk.PolicyType.NEVER, Gtk.PolicyType.AUTOMATIC)
        sidebar_scroll.set_vexpand(True)
        sidebar_scroll.set_child(self._list_box)
        sidebar.append(sidebar_scroll)
        root.set_start_child(sidebar)

        editor = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        editor.set_margin_top(18)
        editor.set_margin_bottom(12)
        editor.set_margin_start(20)
        editor.set_margin_end(20)
        editor.set_hexpand(True)
        editor.set_vexpand(True)

        self._title_entry = Gtk.Entry()
        self._title_entry.update_property(
            [Gtk.AccessibleProperty.LABEL], ["Note title"]
        )
        self._title_entry.set_placeholder_text("Note title")
        self._title_entry.add_css_class("title-2")
        self._title_entry.connect("changed", self._on_content_changed)
        editor.append(self._title_entry)

        self._text_buffer = Gtk.TextBuffer()
        self._text_buffer.connect("changed", self._on_content_changed)
        text_view = Gtk.TextView(buffer=self._text_buffer)
        text_view.update_property(
            [Gtk.AccessibleProperty.LABEL], ["Note content"]
        )
        text_view.set_wrap_mode(Gtk.WrapMode.WORD_CHAR)
        text_view.set_left_margin(6)
        text_view.set_right_margin(6)
        text_view.set_top_margin(8)
        text_view.set_bottom_margin(8)
        text_view.set_vexpand(True)
        text_view.set_monospace(False)

        text_scroll = Gtk.ScrolledWindow()
        text_scroll.set_policy(Gtk.PolicyType.AUTOMATIC, Gtk.PolicyType.AUTOMATIC)
        text_scroll.set_vexpand(True)
        text_scroll.set_child(text_view)
        editor.append(text_scroll)

        self._status_label = Gtk.Label(label="Saved", xalign=1)
        self._status_label.add_css_class("dim-label")
        editor.append(self._status_label)
        root.set_end_child(editor)

        toolbar = Adw.ToolbarView()
        toolbar.add_top_bar(header)
        toolbar.set_content(root)
        self._window.set_content(toolbar)

    def _find_note(self, note_id: str | None) -> dict[str, str] | None:
        return next((note for note in self._notes if note["id"] == note_id), None)

    def _refresh_sidebar(self) -> None:
        if self._list_box is None:
            return
        while child := self._list_box.get_first_child():
            self._list_box.remove(child)

        selected_row = None
        for note in self._notes:
            row = Gtk.ListBoxRow()
            row._mac_note_id = note["id"]
            label = Gtk.Label(
                label=note["title"] or "Untitled",
                xalign=0,
                max_width_chars=28,
            )
            label.set_ellipsize(Pango.EllipsizeMode.END)
            label.set_margin_top(10)
            label.set_margin_bottom(10)
            label.set_margin_start(10)
            label.set_margin_end(10)
            row.update_property(
                [Gtk.AccessibleProperty.LABEL], [note["title"] or "Untitled"]
            )
            row.set_child(label)
            self._list_box.append(row)
            if note["id"] == self._current_note_id:
                selected_row = row

        if selected_row is not None:
            self._list_box.select_row(selected_row)

    def _load_note(self, note_id: str | None) -> None:
        note = self._find_note(note_id)
        if note is None or self._title_entry is None or self._text_buffer is None:
            return
        self._loading_note = True
        self._current_note_id = note_id
        self._title_entry.set_text(note["title"])
        self._text_buffer.set_text(note["body"])
        self._loading_note = False
        if self._status_label is not None:
            self._status_label.set_text("Saved")

    def _on_note_selected(self, _list_box: Gtk.ListBox, row: Gtk.ListBoxRow | None) -> None:
        if row is None:
            return
        note_id = getattr(row, "_mac_note_id", None)
        if not note_id or note_id == self._current_note_id:
            return
        self._save_now()
        self._load_note(note_id)

    def _update_current_note(self) -> None:
        note = self._find_note(self._current_note_id)
        if note is None or self._title_entry is None or self._text_buffer is None:
            return
        title = self._title_entry.get_text().strip()
        note["title"] = title or "Untitled"
        start, end = self._text_buffer.get_bounds()
        note["body"] = self._text_buffer.get_text(start, end, True)
        if self._list_box is not None:
            row = self._list_box.get_selected_row()
            if row is not None and getattr(row, "_mac_note_id", None) == note["id"]:
                label = row.get_child()
                if isinstance(label, Gtk.Label):
                    label.set_text(note["title"])
                    row.update_property(
                        [Gtk.AccessibleProperty.LABEL], [note["title"]]
                    )

    def _on_content_changed(self, *_args: object) -> None:
        if self._loading_note:
            return
        self._update_current_note()
        if self._status_label is not None:
            self._status_label.set_text("Unsaved changes")
        if self._save_timeout_id:
            GLib.source_remove(self._save_timeout_id)
        self._save_timeout_id = GLib.timeout_add(500, self._autosave_timeout)

    def _autosave_timeout(self) -> bool:
        self._save_timeout_id = 0
        self._save_now()
        return GLib.SOURCE_REMOVE

    def _save_now(self) -> None:
        if self._save_timeout_id:
            GLib.source_remove(self._save_timeout_id)
            self._save_timeout_id = 0
        self._update_current_note()
        try:
            save_notes(self._notes_path, self._notes)
        except OSError as error:
            if self._status_label is not None:
                self._status_label.set_text("Could not save notes")
            print(f"MAC Notes: save failed: {error}", file=sys.stderr)
            return
        if self._status_label is not None:
            self._status_label.set_text("Saved")

    def _on_new_note_action(
        self, _action: Gio.SimpleAction, _parameter: object | None
    ) -> None:
        self._create_note()

    def _create_note(self) -> None:
        self._save_now()
        note = {"id": uuid.uuid4().hex, "title": "Untitled", "body": ""}
        self._notes.insert(0, note)
        self._current_note_id = note["id"]
        self._refresh_sidebar()
        self._load_note(note["id"])
        if self._title_entry is not None:
            self._title_entry.grab_focus()

    def _confirm_delete(self) -> None:
        if self._find_note(self._current_note_id) is None or self._window is None:
            return
        dialog = Adw.MessageDialog.new(
            self._window,
            "Delete this note?",
            "This note will be permanently removed from this device.",
        )
        dialog.add_response("cancel", "Cancel")
        dialog.add_response("delete", "Delete")
        dialog.set_response_appearance("delete", Adw.ResponseAppearance.DESTRUCTIVE)
        dialog.set_default_response("cancel")
        dialog.set_close_response("cancel")
        dialog.connect("response", self._on_delete_response)
        dialog.present()

    def _on_delete_response(self, dialog: Adw.MessageDialog, response: str) -> None:
        if response == "delete":
            if self._save_timeout_id:
                GLib.source_remove(self._save_timeout_id)
                self._save_timeout_id = 0
            self._notes = [note for note in self._notes if note["id"] != self._current_note_id]
            if not self._notes:
                self._notes = default_notes()
            self._current_note_id = self._notes[0]["id"]
            self._refresh_sidebar()
            self._load_note(self._current_note_id)
            self._save_now()
        dialog.close()

    def _on_close_request(self, *_args: object) -> bool:
        self._save_now()
        return False

    def do_shutdown(self) -> None:
        self._save_now()
        Adw.Application.do_shutdown(self)


if __name__ == "__main__":
    raise SystemExit(MacNotesApplication().run(sys.argv))
