import json
import signal
import os
import re
import shlex
import socket
import subprocess
import sys
from pathlib import Path

home = Path.home()
settings = Path(os.getenv("XDG_CONFIG_HOME", home / ".config")) / "graphite-dock"
settings.mkdir(parents=True, exist_ok=True)
os.environ["XDG_DATA_DIRS"] = ":".join((str(home / ".nix-profile/share"),
    "/run/current-system/sw/share", os.environ.get("XDG_DATA_DIRS", "")))
import gi
from gi.repository import Gio, GLib

# The desktop menu and the dock use the same XDG catalogue.
icons = {
    "apps": ("󰀻", "#b3e1ff"),
    "thunar": ("", "#8dcfff"),
    "firefox": ("", "#ffb08e"),
    "graphite-youtube": ("", "#ff888f"),
    "org.telegram.desktop": ("", "#83d7ff"),
    "code": ("󰨞", "#80c6ff"),
    "kitty": ("", "#dcefff"),
    "graphite-codex": ("󰚩", "#95ebd6"),
    "discord": ("", "#a9acff"),
    "nvim": ("", "#9cdeb0"),
    "org.pulseaudio.pavucontrol": ("󰕾", "#8cdafb"),
    "graphite-fastfetch": ("", "#93bef8"),
    "nixos-manual": ("", "#a3c9ff"),
    "nvidia-settings": ("󰢮", "#bbdf98"),
    "thunar-bulk-rename": ("󰑕", "#ffcd9b"),
    "thunar-settings": ("󰉗", "#8dcfff"),
    "rofi": ("", "#c3dcf0"),
    "rofi-theme-selector": ("󰏘", "#dab4ff"),
}
aliases = {"telegram": "org.telegram.desktop", "code-url-handler": "code",
           "org.xfce.thunar": "thunar", "codex": "graphite-codex", "fastfetch": "graphite-fastfetch",
           "pavucontrol": "org.pulseaudio.pavucontrol", "org.mozilla.firefox": "firefox"}
catalog = {}


def read(name, default):
    try:
        return json.loads((settings / name).read_text())
    except (OSError, ValueError):
        return default


def save(name, value):
    tmp = settings / (name + "." + str(os.getpid()))
    tmp.write_text(json.dumps(value, indent=2, ensure_ascii=False) + "\n")
    tmp.replace(settings / name)


def scan():
    catalog.clear()
    for app in Gio.AppInfo.get_all():
        if not app.should_show() or not app.get_id() or not app.get_filename():
            continue
        key = app.get_id().removesuffix(".desktop")
        catalog[key] = app
        for name in (key, app.get_startup_wm_class()):
            if name:
                aliases[name.lower()] = key


def label(key):
    if key == "apps":
        return "Applications  ·  Super + Space"
    return catalog[key].get_name() if key in catalog else key.removeprefix("window:")


def command(key):
    if key == "apps":
        return ["graphite-apps"]
    if key == "kitty":
        return ["kitty", "--single-instance", "--instance-group", "desktop"]
    if key == "nvim":
        return ["kitty", "--class", "nvim", "-e", "nvim"]
    if key in catalog:
        return ["@gio@", "launch", catalog[key].get_filename()]
    return []


def dispatch(expr):
    GLib.spawn_async(["hyprctl", "dispatch", expr], flags=GLib.SpawnFlags.SEARCH_PATH)


def launch(key):
    argv = command(key)
    if argv:
        dispatch("hl.dsp.exec_cmd(" + json.dumps(shlex.join(argv), ensure_ascii=False) + ")")


def panel():
    return read("panel.json", [])


def write_bar(pins, reload_bar=True):
    config = json.loads((home / ".config/waybar/config").read_text())
    for i, key in enumerate(pins):
        if key not in catalog:
            continue
        name = "custom/pin" + str(i)
        config["modules-left"].append(name)
        config[name] = {
            "format": icons.get(key, ("󰏗", ""))[0] + " ",
            "tooltip-format": GLib.markup_escape_text(label(key)) + "  ·  Right-click to unpin",
            "on-click": shlex.join(["graphite-dock", "--open", key]),
            "on-click-right": shlex.join(["graphite-dock", "--remove-pin", key]),
        }
    save("waybar.json", config)
    if reload_bar:
        subprocess.run(["systemctl", "--user", "kill", "--signal=SIGUSR2", "desktop-waybar.service"])


def toggle_panel(key, add):
    pins = [x for x in panel() if x != key]
    if add:
        pins.append(key)
    save("panel.json", pins)
    write_bar(pins)


# Only independent packages and shortcuts have an uninstall action.
targets = {
    "firefox": "Firefox and its YouTube shortcut", "code": "Visual Studio Code",
    "discord": "Discord", "org.telegram.desktop": "Telegram", "graphite-codex": "Codex",
    "graphite-fastfetch": "Fastfetch", "graphite-youtube": "YouTube shortcut",
    "org.pulseaudio.pavucontrol": "Volume Control",
    "nvim": "Neovim", "thunar": "Thunar, Bulk Rename and Thunar Preferences",
}
system_apps = {"nvim", "thunar", "org.pulseaudio.pavucontrol"}


def package_key(key):
    return "thunar" if key in ("thunar-bulk-rename", "thunar-settings") else key


def local_entry(key):
    app = catalog.get(key)
    if not app or not re.fullmatch(r"graphite-local-[a-f0-9-]+", key):
        return None
    f = Path(app.get_filename())
    folder = Path(GLib.get_user_data_dir()) / "applications"
    return f if f == folder / (key + ".desktop") and not f.is_symlink() else None


def uninstall(key):
    import fcntl
    target = package_key(key)
    local = local_entry(key)
    if target not in targets and not local:
        return
    name = "this local shortcut" if local else targets[target]
    print("Remove " + name + "?")
    print("Personal files and application data will be kept.")
    if target in system_apps:
        print("This will rebuild NixOS. Check your configuration for other pending changes.")
    elif not local:
        print("This will apply your Home Manager configuration, including any pending changes.")
    if input("Type YES to remove, or press Enter to cancel.  ") != "YES":
        return
    if local:
        backup = settings / "removed-shortcuts"
        backup.mkdir(exist_ok=True)
        local.replace(backup / local.name)
        return
    repo = home / "nixos-config"
    system = target in system_apps
    path = repo / ("modules/removed.json" if system else "home/removed.json")
    with (settings / "remove.lock").open("w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        old = path.read_text()
        new = json.dumps(sorted(set(json.loads(old)) | {target}), indent=2) + "\n"
        tmp = path.with_suffix(".json.new")
        tmp.write_text(new)
        tmp.replace(path)
        run = ["sudo", "nixos-rebuild", "switch", "--flake", ".#desktop"] if system else [
            "home-manager", "switch", "--flake", ".#" + os.environ["USER"]]
        ok = False
        try:
            ok = subprocess.run(run, cwd=repo).returncode == 0
        finally:
            if not ok and path.read_text() == new:
                tmp.write_text(old)
                tmp.replace(path)
        if not ok:
            input("Rebuild failed. Check the log above. Press Enter to close.")
            return
    subprocess.run(["systemctl", "--user", "kill", "--signal=SIGUSR2", "desktop-graphite-dock.service"])
    print("Removed " + name)


def confirm_uninstall(key):
    if launcher_open:
        hide_apps()
    argv = ["kitty", "--title", "Remove application", "-e", "graphite-dock", "--uninstall", key]
    dispatch("hl.dsp.exec_cmd(" + json.dumps(shlex.join(argv)) + ")")


scan()
resident = sys.argv[1:] == ["--apps-server"]
search_only = resident or sys.argv[1:] == ["--apps"]
if len(sys.argv) > 1 and not search_only:
    if sys.argv[1] == "--uninstall":
        uninstall(sys.argv[2])
    elif sys.argv[1] == "--init-panel":
        write_bar(panel(), False)
    elif sys.argv[1] == "--remove-pin":
        toggle_panel(sys.argv[2], False)
    elif sys.argv[1] == "--open":
        launch(sys.argv[2])
    sys.exit(0)

gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
gi.require_version("GtkLayerShell", "0.1")
gi.require_version("GdkPixbuf", "2.0")
from gi.repository import GLibUnix, Gdk, GdkPixbuf, Pango, Gtk, GtkLayerShell as Layer

prefs = {"hidden": [], "running": [], "center": 0.5, "gap": 18}
prefs.update(read("state.json", {}))
display = Gdk.Display.get_default()
monitor = display.get_monitor(0)
screen = monitor.get_geometry()
groups = {}
known_windows = set()
active = None
tiles = {}
over = set()
busy = drag = occupied = False
scheduled = hide_timer = 0
css = Gtk.CssProvider()
style = b"""

#backdrop { background: transparent; }
#dock, #trigger { background: transparent; }
"""
if search_only:
    style += b"""
#palette {
  background: rgba(9, 18, 29, 0.93);
  color: #cbd5dd;
  border: 1px solid rgba(148, 195, 225, 0.17);
  border-radius: 13px;
  padding: 14px 16px 12px;
}
#palette *, menu, menuitem, tooltip label {
  font-family: "Segoe UI", Arial, "JetBrainsMono Nerd Font", sans-serif;
  font-size: 13px;
  font-weight: 500;
  text-shadow: none;
  box-shadow: none;
}
#palette #snow { color: #a3ddff; font-size: 20px; padding: 0 6px 0 5px; }
#palette button, #palette entry {
  min-width: 0;
  min-height: 0;
  padding: 0;
  border-radius: 8px;
  background: transparent;
  border: none;
  color: #cbd5dd;
  transition: background-color 100ms ease;
}
#palette entry {
  background: rgba(5, 12, 20, 0.67);
  border: 1px solid rgba(148, 195, 225, 0.24);
  color: #e8f2fb;
  caret-color: #93d7ff;
  padding: 0 12px;
  min-height: 34px;
}
#palette entry:focus { border-color: rgba(147, 215, 255, .68); }
#palette entry image { color: #93d7ff; }
#palette entry selection { background: #93d7ff; color: #10161b; }
#palette #action { padding: 7px 13px; color: #a3ddff; background: rgba(147, 215, 255, .08); }
#palette #action:hover, #palette #card:hover { background: #26343e; color: #e8f2fb; }
#palette #card { color: #b7c8d6; }
#palette #slot.chosen #card { background: rgba(147, 215, 255, .085); }
#palette #slot.chosen #card:hover { background: #26343e; }
#palette #appname { padding: 2px 9px; border-radius: 8px; }
#palette #slot.chosen #appname, #palette #action:checked,
#palette #action:active, #palette #card:active #appname {
  background: #93d7ff;
  color: #10161b;
  font-weight: bold;
}
#palette #addpin {
  min-width: 20px;
  min-height: 20px;
  margin: 5px 6px 0 0;
  background: rgba(147, 215, 255, .09);
  color: #93d7ff;
  border-radius: 7px;
}
#palette #addpin.pinned { color: #b7c8d6; background: rgba(183, 200, 214, .09); }
#palette #addpin:hover { background: #93d7ff; color: #10161b; }
#palette #footer { padding: 10px 4px 0; border-top: 1px solid rgba(148, 195, 225, .17); }
#palette #footer label { font-size: 12px; color: #9db3c4; }
#palette #formtitle { color: #93d7ff; font-weight: bold; }
#palette scrollbar, #palette viewport, #palette scrolledwindow { background: transparent; border: none; }
#palette scrollbar slider { min-width: 3px; background: #83909b; border: none; border-radius: 3px; }
"""
else:
    style += b"""
#shelf {
  background: rgba(9, 18, 29, 0.93);
  color: #cbd5dd;
  border: 1px solid rgba(148, 195, 225, 0.17);
  border-radius: 13px;
  padding: 4px 8px 5px;
}
#shelf separator { margin: 9px 5px; background: rgba(148, 195, 225, 0.25); min-width: 1px; }
#grip { color: #b7c8d6; font-size: 19px; padding: 0 3px; }
#grip:hover separator { background: #93d7ff; }
#tile { border-radius: 8px; background: transparent; transition: background-color 150ms ease; }
#tile:hover, #tile.hover { background: #26343e; }
#glyph { font-family: "JetBrainsMono Nerd Font"; }
#indicator { border-radius: 3px; background: transparent; }
#indicator.running { background: #83909b; }
#indicator.focused { background: #93d7ff; }
"""
style += b"""
menu {
  background: #09121d;
  color: #cbd5dd;
  padding: 6px;
  border: 1px solid rgba(148, 195, 225, 0.17);
  border-radius: 13px;
}
menuitem { padding: 8px 14px; border-radius: 8px; }
menuitem:hover { background: #93d7ff; color: #10161b; }
menuitem:disabled { color: #83909b; }
menu separator { background: rgba(148, 195, 225, 0.17); min-height: 1px; margin: 5px; }
tooltip { background: #191f25; border: none; border-radius: 8px; }
tooltip label { color: #e2edf7; }
"""
css.load_from_data(style)
Gtk.StyleContext.add_provider_for_screen(Gdk.Screen.get_default(), css, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)


# Use elapsed frame time, independent of the output refresh rate.
def ease(t):
    return t * t * (3 - 2 * t)


class Transition:
    def __init__(self, widget, draw, duration, done=None):
        self.widget, self.draw, self.done = widget, draw, done
        self.duration = duration * 1000
        self.progress = 0.0
        self.target = 0
        self.running = False
        self.draw(0.0)

    def start(self, visible):
        target = int(visible)
        if self.target == target:
            return
        self.target = target
        self.previous = GLib.get_monotonic_time()
        if not self.running:
            self.running = True
            self.widget.add_tick_callback(self.tick)

    def tick(self, widget, clock):
        now = max(self.previous, clock.get_frame_time())
        step = (now - self.previous) / self.duration
        self.previous = now
        if self.target:
            self.progress = min(1.0, self.progress + step)
        else:
            self.progress = max(0.0, self.progress - step)
        self.draw(ease(self.progress))
        self.running = self.progress != self.target
        if not self.running and self.done:
            self.done()
        return self.running


def finish_fade():
    if not fade.target:
        window.hide()
    if layout_pending:
        schedule()


def animate(showing):
    if showing and not window.get_visible():
        window.show_all()
    fade.start(showing)


def show():
    global hide_timer
    hide_timer = 0
    animate(bool(over or busy or drag or not occupied))
    return False


def visibility(now=False):
    global hide_timer
    if launcher_open:
        return
    if hide_timer:
        GLib.source_remove(hide_timer)
        hide_timer = 0
    if now or over or busy or drag or not occupied:
        show()
    elif window.get_visible():
        hide_timer = GLib.timeout_add(280, show)


def cross(widget, event):
    if widget == window and occupied and not fade.target:
        over.discard(widget)
        return False
    if event.detail != Gdk.NotifyType.INFERIOR:
        if event.type == Gdk.EventType.ENTER_NOTIFY:
            over.add(widget)
        else:
            over.discard(widget)
        visibility()
    return False


def surface(name):
    win = Gtk.Window()
    win.set_name(name)
    Layer.init_for_window(win)
    Layer.set_namespace(win, "graphite-" + name)
    Layer.set_layer(win, Layer.Layer.OVERLAY)
    Layer.set_monitor(win, monitor)
    Layer.set_exclusive_zone(win, -1)
    Layer.set_keyboard_mode(win, Layer.KeyboardMode.NONE)
    for side in (Layer.Edge.BOTTOM, Layer.Edge.LEFT):
        Layer.set_anchor(win, side, True)
    win.set_visual(win.get_screen().get_rgba_visual())
    win.set_resizable(False)
    win.add_events(Gdk.EventMask.ENTER_NOTIFY_MASK | Gdk.EventMask.LEAVE_NOTIFY_MASK)
    win.connect("enter-notify-event", cross)
    win.connect("leave-notify-event", cross)
    return win


window = surface("dock")
trigger = surface("trigger")
row = Gtk.Box(spacing=2)
row.set_name("shelf")
window.add(row)
layout_pending = False
fade = Transition(window, row.set_opacity, 130, finish_fade)


def place():
    width = row.get_preferred_width().natural_width
    left = round(screen.width * prefs["center"] - width / 2)
    left = max(6, min(screen.width - width - 6, left))
    Layer.set_margin(window, Layer.Edge.LEFT, left)
    Layer.set_margin(window, Layer.Edge.BOTTOM, prefs["gap"])
    Layer.set_margin(trigger, Layer.Edge.LEFT, left)
    trigger.set_size_request(max(1, width), 4)
    trigger.show_all()


def query(kind):
    try:
        with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as channel:
            channel.settimeout(.15)
            channel.connect(str(runtime / ".socket.sock"))
            channel.sendall(("j/" + kind).encode("ascii"))
            with channel.makefile("rb") as response:
                return json.load(response)
    except (OSError, ValueError):
        return json.loads(subprocess.check_output(["hyprctl", "-j", kind], timeout=1))


def position():
    pt = query("cursorpos")
    return pt["x"], pt["y"]


def drag_tick():
    if not drag:
        return False
    x, y = position()
    dx, dy, origin, gap = drag
    half = (row.get_preferred_width().natural_width / 2 + 6) / screen.width
    prefs["center"] = max(half, min(1 - half, origin + (x - dx) / screen.width))
    prefs["gap"] = max(8, min(140, gap + dy - y))
    place()
    return True


def release(widget, event):
    global drag
    if drag:
        drag_tick()
        drag = False
        save("state.json", prefs)
        schedule()
        visibility()
    return True


def change(key, mode):
    for field in ("running", "hidden"):
        if key in prefs[field]:
            prefs[field].remove(key)
    if mode:
        prefs[mode].append(key)
    save("state.json", prefs)
    if search_only:
        sync_dock()
    schedule()


def reset(position_only):
    if position_only:
        prefs.update(center=0.5, gap=18)
    else:
        prefs.update(hidden=[], running=[])
    save("state.json", prefs)
    if search_only:
        sync_dock()
    schedule()


def menu_done(*_):
    global busy
    busy = False
    over.clear()
    schedule()


def popup(widget, event, key):
    global busy
    busy = True
    menu = Gtk.Menu()
    menu.attach_to_widget(widget, None)

    def item(name, callback, parent=menu):
        option = Gtk.MenuItem(label=name)
        option.connect("activate", lambda *_: callback())
        parent.append(option)

    if key in catalog:
        if pinned(key):
            item("Unpin from taskbar", lambda: change(key, "running"))
        else:
            item("Pin to taskbar", lambda: change(key, None))
        if launcher_open:
            add = key not in panel()
            item("Pin to top bar" if add else "Unpin from top bar", lambda: toggle_panel(key, add))
        if package_key(key) in targets or local_entry(key):
            caption = "Remove shortcut…" if local_entry(key) or key == "graphite-youtube" else "Uninstall…"
            item(caption, lambda: confirm_uninstall(key))
        else:
            info = Gtk.MenuItem(label="System component")
            info.set_sensitive(False)
            menu.append(info)
    elif key in ("apps", None):
        item("Applications", lambda: GLib.idle_add(open_grid))
        item("Show all applications", lambda: reset(False))
        item("Reset position", lambda: reset(True))
    else:
        item("Hide from taskbar", lambda: change(key, "hidden"))
    menu.connect("hide", menu_done)
    def detach():
        if menu.get_attach_widget() is not None:
            menu.detach()
        return False

    menu.connect("hide", lambda *_: GLib.idle_add(detach))
    menu.show_all()
    menu.popup_at_pointer(event)


def open_grid():
    launch("apps")
    return False


def press(widget, event, key):
    global drag
    if event.type != Gdk.EventType.BUTTON_PRESS:
        return True
    if event.button == 3:
        popup(widget, event, key)
    elif key is None and event.button == 1:
        drag = (*position(), prefs["center"], prefs["gap"])
        GLib.timeout_add(30, drag_tick)
    elif event.button in (1, 2) and key:
        addresses = groups.get(key, [])
        if not addresses or event.button == 2:
            launch(key)
        else:
            index = (addresses.index(active) + 1) % len(addresses) if active in addresses else 0
            address = addresses[index]
            if re.fullmatch(r"0x[0-9a-fA-F]+", address):
                dispatch('hl.dsp.focus({window="address:' + address + '"})')
    return True


theme = Gtk.IconTheme.new()
theme.set_custom_theme("Conflux")
art = {
    "apps": "input-dialpad", "thunar": "system-file-manager", "firefox": "firefox",
    "graphite-youtube": "youtube", "org.telegram.desktop": "telegram", "code": "vscode",
    "kitty": "kitty", "graphite-codex": "chatgpt", "discord": "discord",
    "nvim": "neovim", "org.pulseaudio.pavucontrol": "pavucontrol", "graphite-fastfetch": "distributor-logo-nixos",
    "nixos-manual": "system-help", "nvidia-settings": "nvidia-settings",
    "thunar-bulk-rename": "accessories-text-editor", "thunar-settings": "settings",
    "rofi": "system-search", "rofi-theme-selector": "preferences-desktop-theme",
}
names = {"thunar": "Files", "nvim": "Neovim", "code": "VS Code", "kitty": "Kitty",
         "nvidia-settings": "NVIDIA Settings", "rofi-theme-selector": "Rofi Themes"}
artwork = {}


def pixbuf(key, size):
    if (key, size) not in artwork:
        icon = catalog[key].get_icon() if key in catalog else None
        if key in art or not icon:
            icon = Gio.ThemedIcon.new(art.get(key, key.removeprefix("window:").lower()))
        try:
            info = theme.lookup_by_gicon(icon, size, Gtk.IconLookupFlags.FORCE_SIZE)
            if info:
                artwork[key, size] = info.load_icon()
        except GLib.Error:
            pass
        if (key, size) not in artwork:
            artwork[key, size] = theme.load_icon("application-x-executable", size, Gtk.IconLookupFlags.FORCE_SIZE)
    return artwork[key, size]


def add_tile(key, side):
    tile = Gtk.EventBox()
    tile.set_name("tile")
    tile.set_tooltip_text(label(key))
    stack = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
    tile.add(stack)
    tile.connect("button-press-event", press, key)
    image = Gtk.Image()
    base, zoom = round(side * .74), round(side * .93)
    icon = pixbuf(key, 96)

    scaled = {}
    last_size = None

    def draw(fraction):
        nonlocal last_size
        size = round(base + (zoom - base) * fraction)
        if size == last_size:
            return
        if size not in scaled:
            scaled[size] = icon.scale_simple(size, size, GdkPixbuf.InterpType.HYPER)
        image.set_from_pixbuf(scaled[size])
        last_size = size

    image.set_size_request(side, side)
    stack.add(image)
    dot = Gtk.Box(halign=Gtk.Align.CENTER)
    dot.set_name("indicator")
    stack.add(dot)
    tiles[key] = dot
    zoom_animation = Transition(image, draw, 105)

    def hover(widget, event):
        if event.detail != Gdk.NotifyType.INFERIOR:
            entered = event.type == Gdk.EventType.ENTER_NOTIFY
            ctx = widget.get_style_context()
            (ctx.add_class if entered else ctx.remove_class)("hover")
            zoom_animation.start(entered)
        return False

    tile.connect("enter-notify-event", hover)
    tile.connect("leave-notify-event", hover)
    row.add(tile)


def rebuild(keys):
    for widget in row.get_children():
        widget.destroy()
    tiles.clear()
    side = min(46, max(24, (screen.width - 86) // len(keys) - 2))
    for key in keys:
        add_tile(key, side)
        if key == "apps":
            handle = Gtk.EventBox()
            handle.set_name("grip")
            handle.add(Gtk.Separator(orientation=Gtk.Orientation.VERTICAL))
            handle.set_tooltip_text("Drag to move  ·  Right-click for options")
            handle.connect("button-press-event", press, None)
            handle.connect("button-release-event", release)
            row.add(handle)
    row.show_all()


def refresh():
    global active, scheduled, occupied, layout_pending
    scheduled = 0
    if busy or drag:
        return False
    try:
        clients = [c for c in query("clients") if c.get("class") != "graphite-search"]
        workspace = query("activeworkspace")
    except (ValueError, subprocess.SubprocessError):
        schedule()
        return False
    was_occupied = occupied
    occupied = any(c["mapped"] and not c["hidden"] and c["workspace"]["id"] == workspace["id"] for c in clients)
    opened = occupied and (not was_occupied or any(c["mapped"] and not c["hidden"] and
        c["address"] not in known_windows for c in clients if c.get("workspace", {}).get("id") == workspace.get("id")))
    known_windows.clear()
    known_windows.update(c["address"] for c in clients)
    if opened:
        over.clear()
    groups.clear()
    active = None
    for c in clients:
        if not c["mapped"] or c["hidden"]:
            continue
        name = c["class"] or c["initialClass"] or "Window"
        key = aliases.get(name.lower(), aliases.get(c["initialClass"].lower(), "window:" + name))
        groups.setdefault(key, []).append(c["address"])
        if c["focusHistoryID"] == 0:
            active = c["address"]

    order = list(icons)
    available = sorted(catalog, key=lambda k: (order.index(k) if k in icons else len(order), label(k)))
    keys = ["apps"] + [k for k in available if k not in prefs["hidden"] and
                       (k not in prefs["running"] or k in groups)]
    keys.extend(k for k in groups if k not in catalog and k not in prefs["hidden"])
    # Freeze the outgoing shelf. A newly opened unpinned app would otherwise
    # add a tile and shift every visible icon sideways for a few frames.
    if occupied and window.get_visible() and (opened or (fade.running and not fade.target)):
        layout_pending = True
        visibility(now=True)
        return False
    layout_pending = False
    if keys != list(tiles):
        rebuild(keys)
    for key, dot in tiles.items():
        ctx = dot.get_style_context()
        for flag in ("running", "focused"):
            ctx.remove_class(flag)
        focused = active in groups.get(key, ())
        dot.set_size_request(15 if focused else 5, 3)
        if key in groups:
            ctx.add_class("focused" if focused else "running")
    place()
    visibility(now=opened)
    return False


def schedule(*_):
    global scheduled
    if search_only:
        GLib.idle_add(redraw_apps)
        return
    if not scheduled:
        scheduled = GLib.timeout_add(6, refresh)


def events_ready(source, condition):
    data = source.recv(65536)
    if not data:
        Gtk.main_quit()
        return False
    if any(token in data for token in (b"openwindow>>", b"closewindow>>", b"activewindowv2>>",
                                      b"movewindow>>", b"workspace>>", b"workspacev2>>", b"changefloatingmode>>")):
        schedule()
    return True


def changed(*_):
    scan()
    schedule()


# Shared launcher and dock preferences. Launches are dispatched by Hyprland.
launcher = None
launcher_open = False
cards = []
chosen = 0
forms = False


def pinned(key):
    return key not in prefs["hidden"] and key not in prefs["running"]


def toggle_excluded(key):
    hidden = prefs.setdefault("excluded", [])
    if key in hidden:
        hidden.remove(key)
    else:
        hidden.append(key)
    save("state.json", prefs)
    sync_dock()
    redraw_apps()


def sync_dock():
    subprocess.run(["systemctl", "--user", "kill", "--kill-whom=main", "--signal=SIGUSR2",
                    "desktop-graphite-dock.service"])


def hide_apps(*_):
    global launcher_open
    if not resident:
        GLib.idle_add(Gtk.main_quit)
    elif launcher_open:
        launcher_open = False
        launcher.hide()
        # Drop query text, drafts and selection before the next invocation.
        entry.set_text("")
        titlebox.set_text("")
        execbox.set_text("")
        manage.set_active(False)
    return True


def unfocused(*_):
    if not busy:
        hide_apps()
    return False


def pin_button(button, key):
    change(key, "hidden" if pinned(key) else None)


def open_from_menu(key):
    hide_apps()
    launch(key)


def context(widget, event, key):
    if event.button == 3:
        popup(widget, event, key)
        return True
    return False


def select(index):
    global chosen
    if not cards:
        return
    chosen = max(0, min(index, len(cards) - 1))
    for i, (key, widget) in enumerate(cards):
        ctx = widget.get_style_context()
        if i == chosen:
            ctx.add_class("chosen")
        else:
            ctx.remove_class("chosen")
    adj = scroll.get_vadjustment()
    rect = cards[chosen][1].get_allocation()
    if rect.height > 1:
        adj.clamp_page(rect.y, rect.y + rect.height + 2)


def redraw_apps(*_):
    if not launcher_open or forms:
        return
    term = entry.get_text().strip().casefold()
    excluded = prefs.get("excluded", [])
    cards.clear()
    for child in grid.get_children():
        child.destroy()
    order = list(icons)
    keys = sorted(catalog, key=lambda k: (order.index(k) if k in icons else len(order), label(k)))
    for key in keys:
        if key in excluded and not manage.get_active():
            continue
        title = names.get(key, label(key))
        if term and term not in (title + " " + label(key) + " " + key).casefold():
            continue
        overlay = Gtk.Overlay()
        overlay.set_name("slot")
        tile = Gtk.Button()
        tile.set_name("card")
        tile.set_size_request(153, 104)
        tile.set_tooltip_text(label(key))
        tile.set_can_focus(False)
        tile.connect("clicked", lambda _, k=key: open_from_menu(k))
        tile.connect("button-press-event", context, key)
        body = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=6)
        body.set_valign(Gtk.Align.CENTER)
        body.add(Gtk.Image.new_from_pixbuf(pixbuf(key, 52)))
        text = Gtk.Label(label=title)
        text.set_ellipsize(Pango.EllipsizeMode.END)
        text.set_name("appname")
        text.set_halign(Gtk.Align.CENTER)
        text.set_max_width_chars(16)
        body.add(text)
        tile.add(body)
        overlay.add(tile)
        action = Gtk.Button()
        action.set_name("addpin")
        action.set_can_focus(False)
        action.set_halign(Gtk.Align.END)
        action.set_valign(Gtk.Align.START)
        if manage.get_active():
            action.set_label("+" if key in excluded else "−")
            action.set_tooltip_text("Show in launcher" if key in excluded else "Hide from launcher")
            action.connect("clicked", lambda _, k=key: toggle_excluded(k))
            if key in excluded:
                tile.set_opacity(.42)
        else:
            action.set_label("−" if pinned(key) else "+")
            action.set_tooltip_text("Remove from taskbar" if pinned(key) else "Add to taskbar")
            action.connect("clicked", pin_button, key)
            if pinned(key):
                action.get_style_context().add_class("pinned")
        overlay.add_overlay(action)
        grid.attach(overlay, len(cards) % 5, len(cards) // 5, 1, 1)
        cards.append((key, overlay))
    # Keep the menu anchored while filtering. Base the height on the unfiltered list.
    count = sum(manage.get_active() or k not in excluded for k in catalog)
    rows = max(1, min(4, (count + 4) // 5))
    scroll.set_size_request(797, min(rows * 112 - 8, screen.height - 190))
    empty.set_visible(not cards)
    tip.set_text("Show or hide apps in search" if manage.get_active() else "＋ / −    Edit taskbar      ·      Right-click for options")
    grid.show_all()
    select(0)
    scroll.get_vadjustment().set_value(0)
    entry.grab_focus()


def keyboard(widget, event):
    if busy:
        return False
    key = event.keyval
    if key == Gdk.KEY_Escape:
        if forms:
            edit_shortcut(False)
        else:
            hide_apps()
        return True
    if forms:
        return False
    if key in (Gdk.KEY_Return, Gdk.KEY_KP_Enter):
        if cards:
            open_from_menu(cards[chosen][0])
        return True
    steps = {Gdk.KEY_Left: -1, Gdk.KEY_Right: 1, Gdk.KEY_Up: -5, Gdk.KEY_Down: 5}
    if key in steps:
        select(chosen + steps[key])
        return True
    return False


def edit_shortcut(visible):
    global forms
    forms = visible
    page.set_visible(not visible)
    form.set_visible(visible)
    if visible:
        titlebox.set_text("")
        execbox.set_text("")
        status.set_text("Enter an executable and optional arguments")
        titlebox.grab_focus()
    else:
        entry.set_text("")
        redraw_apps()


def add_shortcut(*_):
    name = titlebox.get_text().strip()
    try:
        args = shlex.split(execbox.get_text())
        if not name or not args or not GLib.find_program_in_path(args[0]):
            raise ValueError()
        data = GLib.KeyFile()
        for field, value in [("Type", "Application"), ("Name", name),
                             ("Icon", "application-default-icon"), ("Terminal", "false"),
                             ("Exec", shlex.join(args).replace("%", "%%"))]:
            data.set_string("Desktop Entry", field, value)
        folder = Path(GLib.get_user_data_dir()) / "applications"
        folder.mkdir(parents=True, exist_ok=True)
        dest = folder / ("graphite-local-" + GLib.uuid_string_random() + ".desktop")
        data.save_to_file(str(dest))
    except (OSError, ValueError, GLib.Error):
        status.set_text("Check the name and executable path")
        return
    scan()
    app = Gio.DesktopAppInfo.new_from_filename(str(dest))
    if app:
        catalog[dest.stem] = app
    edit_shortcut(False)
    sync_dock()
    schedule()


def button(title, action):
    widget = Gtk.Button(label=title)
    widget.set_name("action")
    widget.set_can_focus(False)
    widget.connect("clicked", action)
    return widget


def make_launcher():
    global launcher, page, grid, tip, empty, entry, scroll, manage, form, titlebox, execbox, status
    launcher = Gtk.Window()
    launcher.set_title("Applications")
    launcher.set_decorated(False)
    launcher.set_resizable(False)
    launcher.set_type_hint(Gdk.WindowTypeHint.DIALOG)
    launcher.set_position(Gtk.WindowPosition.CENTER)
    launcher.connect("focus-out-event", unfocused)
    launcher.set_visual(launcher.get_screen().get_rgba_visual())
    launcher.set_name("backdrop")
    launcher.connect("key-press-event", keyboard)
    launcher.connect("delete-event", hide_apps)
    shell = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
    shell.set_name("palette")
    launcher.add(shell)
    page = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
    shell.add(page)
    top = Gtk.Box(spacing=8)
    snow = Gtk.Label(label="")
    snow.set_name("snow")
    top.add(snow)
    entry = Gtk.SearchEntry(placeholder_text="Search applications")
    entry.connect("changed", redraw_apps)
    top.pack_start(entry, True, True, 0)
    manage = Gtk.ToggleButton(label="Manage")
    manage.set_name("action")
    manage.set_can_focus(False)
    manage.connect("toggled", redraw_apps)
    top.add(manage)
    top.add(button("＋  Shortcut", lambda *_: edit_shortcut(True)))
    page.add(top)
    empty = Gtk.Label(label="No applications found")
    results = Gtk.Overlay()
    empty.set_no_show_all(True)
    scroll = Gtk.ScrolledWindow()
    scroll.set_policy(Gtk.PolicyType.NEVER, Gtk.PolicyType.AUTOMATIC)
    scroll.set_overlay_scrolling(True)
    grid = Gtk.Grid(column_spacing=8, row_spacing=8, column_homogeneous=True)
    grid.set_valign(Gtk.Align.START)
    grid.set_halign(Gtk.Align.CENTER)
    scroll.add(grid)
    results.add(scroll)
    results.add_overlay(empty)
    page.add(results)
    footer = Gtk.Box()
    footer.set_name("footer")
    tip = Gtk.Label()
    footer.add(tip)
    footer.pack_end(Gtk.Label(label="↵   Open      ·      Esc   Close"), False, False, 0)
    page.add(footer)
    form = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=14)
    form.set_size_request(460, -1)
    shell.add(form)
    formtitle = Gtk.Label(label="New application shortcut")
    formtitle.set_name("formtitle")
    form.add(formtitle)
    titlebox = Gtk.Entry(placeholder_text="Name")
    execbox = Gtk.Entry(placeholder_text="Command, e.g. kitty -e btop")
    form.add(titlebox)
    form.add(execbox)
    titlebox.connect("activate", lambda *_: execbox.grab_focus())
    execbox.connect("activate", add_shortcut)
    status = Gtk.Label()
    form.add(status)
    line = Gtk.Box(spacing=10, homogeneous=True)
    line.add(button("Cancel", lambda *_: edit_shortcut(False)))
    line.add(button("Add shortcut", add_shortcut))
    form.add(line)


def rescan(*_):
    prefs.update(read("state.json", {}))
    changed()
    return True


def toggle_apps():
    global launcher_open, forms, busy
    if launcher_open:
        return hide_apps()
    prefs.update(read("state.json", {}))
    launcher_open, forms, busy = True, False, False
    page.show_all()
    form.hide()
    redraw_apps()
    launcher.show()
    launcher.present()
    entry.grab_focus()
    return True


def refresh_catalog(*_):
    artwork.clear()
    scan()
    if launcher_open and not forms:
        redraw_apps()


if search_only:
    GLib.set_prgname("graphite-search")
    make_launcher()
    launcher.get_child().show_all()
    form.hide()
    if resident:
        watch = Gio.AppInfoMonitor.get()
        watch.connect("changed", refresh_catalog)
        GLibUnix.signal_add(GLib.PRIORITY_DEFAULT, signal.SIGUSR1, toggle_apps)
        # Cache only icon surfaces. Rebuild from current pins on each show.
        for key in catalog:
            pixbuf(key, 56)
        # Prepare font metrics without mapping a window at login.
        launcher_open = True
        redraw_apps()
        launcher.get_preferred_size()
        launcher.realize()
        launcher_open = False
        address = os.environ.get("NOTIFY_SOCKET")
        if address:
            with socket.socket(socket.AF_UNIX, socket.SOCK_DGRAM) as notify:
                notify.sendto(b"READY=1", address.replace("@", "\0", 1) if address.startswith("@") else address)
    else:
        toggle_apps()
    Gtk.main()
    sys.exit(0)

GLibUnix.signal_add(GLib.PRIORITY_DEFAULT, signal.SIGUSR2, rescan)
ipc = socket.socket(socket.AF_UNIX)
runtime = Path(os.environ["XDG_RUNTIME_DIR"]) / "hypr" / os.environ["HYPRLAND_INSTANCE_SIGNATURE"]
ipc.connect(str(runtime / ".socket2.sock"))
GLib.io_add_watch(ipc, GLib.PRIORITY_DEFAULT, GLib.IO_IN | GLib.IO_HUP, events_ready)
watch = Gio.AppInfoMonitor.get()
watch.connect("changed", changed)
refresh()
Gtk.main()
