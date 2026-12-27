#!/usr/bin/env python3
"""Fuzzel menu for StatusNotifierItem tray apps registered with sni-watcher."""
import re
import subprocess
import sys

import dbus

WATCHER_SERVICE = "org.kde.StatusNotifierWatcher"
WATCHER_PATH = "/StatusNotifierWatcher"
WATCHER_IFACE = "org.kde.StatusNotifierWatcher"
ITEM_IFACE = "org.kde.StatusNotifierItem"
FDO_ITEM_IFACE = "org.freedesktop.StatusNotifierItem"
MENU_IFACE = "com.canonical.dbusmenu"
PROPS_IFACE = "org.freedesktop.DBus.Properties"

DBUS_TIMEOUT = 2.0
FATAL_DBUS_ERRORS = frozenset(
    {
        "org.freedesktop.DBus.Error.Disconnected",
        "org.freedesktop.DBus.Error.NameHasNoOwner",
        "org.freedesktop.DBus.Error.NoReply",
        "org.freedesktop.DBus.Error.ServiceUnknown",
        "org.freedesktop.DBus.Error.TimedOut",
        "org.freedesktop.DBus.Error.Timeout",
        "org.freedesktop.DBus.Error.UnknownObject",
    }
)

CONTROL_RE = re.compile(r"[\x00-\x1f\x7f-\x9f\r\n\t]+")


def clean_text(value):
    if not isinstance(value, str):
        return ""
    return CONTROL_RE.sub(" ", value).strip()


def strip_mnemonic(value):
    if not isinstance(value, str):
        return ""
    value = value.replace("__", "\x00").replace("_", "").replace("\x00", "_")
    return clean_text(value)


def notify(summary, body):
    subprocess.run(
        ["notify-send", "--app-name", "tray", summary, body],
        check=False,
    )


def fuzzel_index(prompt, labels):
    result = subprocess.run(
        ["fuzzel", "--dmenu", "--index", "--prompt", prompt],
        input="\n".join(labels) + "\n",
        text=True,
        stdout=subprocess.PIPE,
        check=False,
    )
    raw = result.stdout.strip()
    if result.returncode == 0 and raw.isascii() and raw.isdigit():
        index = int(raw)
        if 0 <= index < len(labels):
            return index
    return None


def activate_item(bus, dest, path):
    try:
        proxy = bus.get_object(dest, path, introspect=False)
    except (dbus.DBusException, ValueError):
        return False
    for iface, method in (
        (ITEM_IFACE, "Activate"),
        (ITEM_IFACE, "ContextMenu"),
        (FDO_ITEM_IFACE, "Activate"),
    ):
        try:
            dbus.Interface(proxy, iface).get_dbus_method(method)(
                dbus.Int32(0), dbus.Int32(0), signature="ii", timeout=DBUS_TIMEOUT
            )
            return True
        except dbus.DBusException:
            continue
    return False


def get_item_props(bus, dest, path):
    proxy = bus.get_object(dest, path, introspect=False)
    props_iface = dbus.Interface(proxy, PROPS_IFACE)
    for iface in (ITEM_IFACE, FDO_ITEM_IFACE):
        try:
            props = dict(props_iface.GetAll(iface, signature="s", timeout=DBUS_TIMEOUT))
            if props:
                return props
        except dbus.DBusException as exc:
            if exc.get_dbus_name() in FATAL_DBUS_ERRORS:
                raise
    props = {}
    for key in ("Title", "Id", "Menu", "ItemIsMenu", "ToolTip"):
        try:
            props[key] = props_iface.Get(
                ITEM_IFACE, key, signature="ss", timeout=DBUS_TIMEOUT
            )
        except dbus.DBusException as exc:
            if exc.get_dbus_name() in FATAL_DBUS_ERRORS:
                raise
    return props


def walk_menu(node, prefix, actions):
    try:
        item_id = int(node[0])
        props = node[1] or {}
        children = node[2] or []
    except (IndexError, TypeError, ValueError):
        return

    if not isinstance(props, dict):
        return
    if props.get("visible") is not None and not bool(props["visible"]):
        return
    if props.get("enabled") is not None and not bool(props["enabled"]):
        return
    if props.get("type", "standard") == "separator":
        return

    label = strip_mnemonic(props.get("label"))
    toggle_type = props.get("toggle-type", "")
    try:
        toggle_state = int(props.get("toggle-state", 0))
    except (TypeError, ValueError):
        toggle_state = 0
    if toggle_type == "radio":
        toggle = "(•) " if toggle_state == 1 else "( ) "
    elif toggle_type == "checkmark":
        toggle = "[✓] " if toggle_state == 1 else "[ ] "
    else:
        toggle = ""

    if not prefix:
        next_prefix = label
    elif not label:
        next_prefix = prefix
    else:
        next_prefix = f"{prefix} › {label}"

    is_submenu = props.get("children-display", "") == "submenu" or len(children) > 0
    if is_submenu:
        for child in children:
            walk_menu(child, next_prefix, actions)
    elif label:
        display = f"{prefix} › {toggle}{label}" if prefix else f"{toggle}{label}"
        actions.append((item_id, display))


def main():
    try:
        bus = dbus.SessionBus()
    except dbus.DBusException as exc:
        print(f"tray.py: session D-Bus unavailable: {exc}", file=sys.stderr)
        return 1

    try:
        watcher = bus.get_object(WATCHER_SERVICE, WATCHER_PATH, introspect=False)
        raw_items = list(
            dbus.Interface(watcher, PROPS_IFACE).Get(
                WATCHER_IFACE,
                "RegisteredStatusNotifierItems",
                signature="ss",
                timeout=DBUS_TIMEOUT,
            )
        )
    except dbus.DBusException:
        raw_items = []

    if not raw_items:
        notify("System tray", "No tray items registered.")
        return 0

    items = []
    for entry in raw_items:
        text = str(entry)
        if "/" not in text:
            continue
        dest, rest = text.split("/", 1)
        if not dest:
            continue
        path = "/" + rest
        try:
            props = get_item_props(bus, dest, path)
        except (dbus.DBusException, ValueError):
            continue

        title = clean_text(props.get("Title"))
        item_id = clean_text(props.get("Id"))
        tooltip = props.get("ToolTip")
        tip = ""
        if isinstance(tooltip, (list, tuple)) and len(tooltip) >= 3:
            tip = clean_text(tooltip[2])
        name = title or item_id or dest
        label = f"{name} ({tip})" if tip and tip != name else name
        raw_menu = props.get("Menu")
        menu_path = (
            str(raw_menu)
            if isinstance(raw_menu, str) and raw_menu.startswith("/")
            else ""
        )
        is_menu = bool(props.get("ItemIsMenu", False))
        items.append((dest, path, name, label, menu_path, is_menu))

    if not items:
        notify("System tray", "No active tray items found.")
        return 0

    selected_idx = fuzzel_index("Tray: ", [item[3] for item in items])
    if selected_idx is None:
        return 0

    dest, item_path, app_title, _label, menu_path, is_menu = items[selected_idx]
    actions = []
    if not is_menu:
        actions.append(("activate", "Activate window"))

    if menu_path and menu_path != "/":
        try:
            menu_obj = bus.get_object(dest, menu_path, introspect=False)
            menu_iface = dbus.Interface(menu_obj, MENU_IFACE)
            try:
                menu_iface.AboutToShow(dbus.Int32(0), signature="i", timeout=DBUS_TIMEOUT)
            except dbus.DBusException:
                pass
            _revision, layout = menu_iface.GetLayout(
                dbus.Int32(0),
                dbus.Int32(-1),
                dbus.Array([], signature="s"),
                signature="iias",
                timeout=DBUS_TIMEOUT,
            )
            for child in layout[2]:
                walk_menu(child, "", actions)
        except (dbus.DBusException, IndexError, TypeError, ValueError):
            pass

    if not actions:
        activate_item(bus, dest, item_path)
        return 0

    action_idx = fuzzel_index(f"{app_title}: ", [a[1] for a in actions])
    if action_idx is None:
        return 0

    chosen = actions[action_idx][0]
    if chosen == "activate":
        activate_item(bus, dest, item_path)
    else:
        try:
            menu_obj = bus.get_object(dest, menu_path, introspect=False)
            menu_iface = dbus.Interface(menu_obj, MENU_IFACE)
            menu_iface.Event(
                dbus.Int32(chosen),
                dbus.String("clicked"),
                dbus.Int32(0, variant_level=1),
                dbus.UInt32(0),
                signature="isvu",
                timeout=DBUS_TIMEOUT,
            )
        except (dbus.DBusException, ValueError) as exc:
            print(f"tray.py: failed to send menu event: {exc}", file=sys.stderr)
            return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
