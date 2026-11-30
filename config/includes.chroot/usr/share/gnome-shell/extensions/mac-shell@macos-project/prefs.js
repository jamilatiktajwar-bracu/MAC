import Adw from 'gi://Adw';
import Gdk from 'gi://Gdk';
import Gio from 'gi://Gio';
import Gtk from 'gi://Gtk';
import GObject from 'gi://GObject';
import { ExtensionPreferences } from 'resource:///org/gnome/Shell/Extensions/js/extensions/prefs.js';

const DEFAULT_FAVORITES = [
  'org.gnome.Nautilus.desktop',
  'org.gnome.Epiphany.desktop',
  'org.gnome.TextEditor.desktop',
  'org.gnome.Settings.desktop',
  'org.gnome.Terminal.desktop',
];

export default class MacShellPreferences extends ExtensionPreferences {
  fillPreferencesWindow(window) {
    const settings = this.getSettings();
    window.default_width = 640;
    window.default_height = 620;

    const page = new Adw.PreferencesPage({
      title: 'MAC Desktop',
      icon_name: 'preferences-desktop',
    });

    const dockGroup = new Adw.PreferencesGroup({
      title: 'Dock',
      description: 'Customize the MAC desktop dock.',
    });

    const autoHide = new Adw.SwitchRow({
      title: 'Automatically hide Dock',
      subtitle: 'Reveal the Dock when the pointer approaches the bottom edge.',
      active: settings.get_boolean('dock-auto-hide'),
    });
    autoHide.connect('notify::active', () => {
      settings.set_boolean('dock-auto-hide', autoHide.active);
    });
    dockGroup.add(autoHide);

    const magnification = new Adw.SwitchRow({
      title: 'Dock icon magnification',
      subtitle: 'Enlarge icons while the pointer hovers over them.',
      active: settings.get_boolean('dock-magnification'),
    });
    magnification.connect('notify::active', () => {
      settings.set_boolean('dock-magnification', magnification.active);
    });
    dockGroup.add(magnification);

    const favoritesGroup = new Adw.PreferencesGroup({
      title: 'Favorite applications',
      description: 'Add, remove, drag to reorder, or use the arrow buttons to change Dock order.',
    });

    const availableApps = Gio.AppInfo.get_all()
      .filter(app => app.should_show() && app.get_id())
      .map(app => ({ id: app.get_id(), name: app.get_name() }))
      .sort((a, b) => a.name.localeCompare(b.name));
    const appNames = availableApps.map(app => app.name);
    const appModel = Gtk.StringList.new(appNames);

    const pickerRow = new Adw.ActionRow({ title: 'Add an application' });
    const appPicker = new Gtk.DropDown({
      model: appModel,
      hexpand: true,
      valign: Gtk.Align.CENTER,
    });
    appPicker.set_expression(Gtk.PropertyExpression.new(Gtk.StringObject.$gtype, null, 'string'));
    appPicker.set_enable_search(true);
    pickerRow.subtitle = availableApps.length
      ? `Search ${availableApps.length} installed applications by name.`
      : 'No installed applications are available to add.';

    const addButton = new Gtk.Button({
      label: 'Add',
      valign: Gtk.Align.CENTER,
    });
    addButton.add_css_class('suggested-action');
    pickerRow.add_suffix(appPicker);
    pickerRow.add_suffix(addButton);
    favoritesGroup.add(pickerRow);

    const favoritesList = new Gtk.ListBox({
      selection_mode: Gtk.SelectionMode.NONE,
      show_separators: true,
    });
    favoritesList.add_css_class('boxed-list');

    const listRows = () => {
      const rows = [];
      for (let row = favoritesList.get_first_child(); row; row = row.get_next_sibling())
        rows.push(row);
      return rows;
    };

    const addFavoriteRow = desktopId => {
      if (!desktopId || listRows().some(row => row._macDesktopId === desktopId))
        return;
      const app = Gio.DesktopAppInfo.new(desktopId);
      const row = new Gtk.ListBoxRow();
      row._macDesktopId = desktopId;
      const content = new Gtk.Box({
        orientation: Gtk.Orientation.HORIZONTAL,
        spacing: 12,
        margin_top: 6,
        margin_bottom: 6,
        margin_start: 12,
        margin_end: 6,
      });
      const label = new Gtk.Label({
        label: app?.get_name() ?? desktopId,
        xalign: 0,
        hexpand: true,
      });
      label.set_tooltip_text(desktopId);
      const moveUpButton = new Gtk.Button({
        icon_name: 'go-up-symbolic',
        tooltip_text: 'Move application up',
        valign: Gtk.Align.CENTER,
      });
      moveUpButton.add_css_class('flat');
      moveUpButton.connect('clicked', () => {
        const index = row.get_index();
        if (index > 0) {
          favoritesList.remove(row);
          favoritesList.insert(row, index - 1);
        }
      });
      const moveDownButton = new Gtk.Button({
        icon_name: 'go-down-symbolic',
        tooltip_text: 'Move application down',
        valign: Gtk.Align.CENTER,
      });
      moveDownButton.add_css_class('flat');
      moveDownButton.connect('clicked', () => {
        const index = row.get_index();
        if (index >= 0 && index < listRows().length - 1) {
          favoritesList.remove(row);
          favoritesList.insert(row, index + 1);
        }
      });
      const removeButton = new Gtk.Button({
        icon_name: 'list-remove-symbolic',
        tooltip_text: 'Remove from Dock favorites',
        valign: Gtk.Align.CENTER,
      });
      removeButton.add_css_class('flat');
      removeButton.connect('clicked', () => favoritesList.remove(row));
      const dragHandle = new Gtk.Label({ label: '⠿', valign: Gtk.Align.CENTER });
      dragHandle.set_tooltip_text('Drag to reorder');
      content.append(dragHandle);
      content.append(label);
      content.append(moveUpButton);
      content.append(moveDownButton);
      content.append(removeButton);
      row.set_child(content);

      const dragSource = new Gtk.DragSource({ actions: Gdk.DragAction.MOVE });
      dragSource.connect('prepare', () => Gdk.ContentProvider.new_for_value(desktopId));
      row.add_controller(dragSource);

      const dropTarget = new Gtk.DropTarget({
        gtypes: [GObject.TYPE_STRING],
        actions: Gdk.DragAction.MOVE,
      });
      dropTarget.connect('drop', (_target, draggedId, _x, y) => {
        const rows = listRows();
        const draggedRow = rows.find(candidate => candidate._macDesktopId === draggedId);
        if (!draggedRow || draggedRow === row)
          return false;
        const sourceIndex = rows.indexOf(draggedRow);
        const targetIndex = rows.indexOf(row);
        let insertIndex = targetIndex + (y > row.get_height() / 2 ? 1 : 0);
        if (sourceIndex < insertIndex)
          insertIndex -= 1;
        favoritesList.remove(draggedRow);
        favoritesList.insert(draggedRow, insertIndex);
        return true;
      });
      row.add_controller(dropTarget);
      favoritesList.append(row);
    };

    const loadFavorites = ids => {
      favoritesList.remove_all();
      ids.forEach(addFavoriteRow);
    };

    loadFavorites(settings.get_strv('dock-favorites'));

    addButton.connect('clicked', () => {
      const selected = appPicker.selected;
      if (availableApps[selected])
        addFavoriteRow(availableApps[selected].id);
    });

    const listRow = new Adw.ActionRow({ title: 'Dock order' });
    listRow.set_child(favoritesList);
    favoritesGroup.add(listRow);

    const saveRow = new Adw.ActionRow({
      title: 'Save Dock favorites',
      subtitle: 'The Dock updates immediately after saving.',
    });
    const saveButton = new Gtk.Button({
      label: 'Save',
      valign: Gtk.Align.CENTER,
    });
    saveButton.add_css_class('suggested-action');
    saveButton.connect('clicked', () => {
      const ids = listRows().map(row => row._macDesktopId);
      settings.set_strv('dock-favorites', ids);
      saveButton.label = 'Saved';
    });
    saveRow.add_suffix(saveButton);
    favoritesGroup.add(saveRow);

    const helpGroup = new Adw.PreferencesGroup({
      title: 'MAC OS',
      description: 'A Debian GNU/Linux desktop prototype using GNOME technologies.',
    });
    const resetRow = new Adw.ActionRow({
      title: 'Restore default favorites',
      subtitle: 'Return the Dock to Files, Web, Text Editor, Settings and Terminal.',
    });
    const resetButton = new Gtk.Button({
      label: 'Restore',
      valign: Gtk.Align.CENTER,
    });
    resetButton.connect('clicked', () => {
      loadFavorites(DEFAULT_FAVORITES);
      settings.set_strv('dock-favorites', DEFAULT_FAVORITES);
      saveButton.label = 'Saved';
    });
    resetRow.add_suffix(resetButton);
    helpGroup.add(resetRow);

    page.add(dockGroup);
    page.add(favoritesGroup);
    page.add(helpGroup);
    window.add(page);
  }
}
