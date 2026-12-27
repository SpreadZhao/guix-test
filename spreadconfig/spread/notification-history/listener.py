#!/usr/bin/env python3
"""Listen to desktop notifications on D-Bus and store them in SQLite."""
import fcntl
import os
import signal
import sqlite3
import sys
import time
from pathlib import Path

import dbus
import dbus.lowlevel
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib


def parse_max_entries():
    raw = os.environ.get("NOTIFICATION_HISTORY_MAX_ENTRIES", "100")
    try:
        value = int(raw, 10)
    except ValueError as exc:
        raise SystemExit(
            "notification-history: NOTIFICATION_HISTORY_MAX_ENTRIES must be a positive integer"
        ) from exc
    if value < 1 or value > 9223372036854775807:
        raise SystemExit(
            "notification-history: NOTIFICATION_HISTORY_MAX_ENTRIES out of range"
        )
    return value


def main():
    max_entries = parse_max_entries()
    data_home = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
    data_dir = data_home / "notification-history"
    os.umask(0o077)
    data_dir.mkdir(parents=True, exist_ok=True)

    lock_file = (data_dir / "listener.lock").open("w", encoding="utf-8")
    conn = None
    bus = None
    try:
        try:
            fcntl.flock(lock_file.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            raise SystemExit(
                "notification-history: a listener is already running for this database"
            )

        database = data_dir / "history.sqlite3"
        conn = sqlite3.connect(database, timeout=5.0, isolation_level=None)
        conn.execute("PRAGMA journal_mode=WAL;")
        conn.execute(
            """
            CREATE TABLE IF NOT EXISTS notifications (
                id INTEGER PRIMARY KEY,
                timestamp_us INTEGER NOT NULL,
                app_name TEXT NOT NULL,
                summary TEXT NOT NULL,
                body TEXT NOT NULL
            );
            """
        )

        pruning_sql = (
            "DELETE FROM notifications WHERE id IN ("
            "SELECT id FROM notifications ORDER BY timestamp_us DESC, id DESC "
            "LIMIT -1 OFFSET ?);"
        )
        conn.execute(pruning_sql, (max_entries,))

        DBusGMainLoop(set_as_default=True)
        bus = dbus.SessionBus(private=True)
        match_rule = (
            "type='method_call',"
            "path='/org/freedesktop/Notifications',"
            "interface='org.freedesktop.Notifications',"
            "member='Notify'"
        )
        bus.call_blocking(
            "org.freedesktop.DBus",
            "/org/freedesktop/DBus",
            "org.freedesktop.DBus.Monitoring",
            "BecomeMonitor",
            "asu",
            ([match_rule], dbus.UInt32(0)),
        )

        loop = GLib.MainLoop()

        def handle_message(_bus, message):
            if (
                isinstance(message, dbus.lowlevel.SignalMessage)
                and message.get_interface() == "org.freedesktop.DBus.Local"
                and message.get_member() == "Disconnected"
            ):
                loop.quit()
                return dbus.lowlevel.HANDLER_RESULT_HANDLED
            if not isinstance(message, dbus.lowlevel.MethodCallMessage):
                return dbus.lowlevel.HANDLER_RESULT_HANDLED
            if (
                message.get_path() != "/org/freedesktop/Notifications"
                or message.get_interface() != "org.freedesktop.Notifications"
                or message.get_member() != "Notify"
                or message.get_signature() != "susssasa{sv}i"
            ):
                return dbus.lowlevel.HANDLER_RESULT_HANDLED
            try:
                args = message.get_args_list(byte_arrays=True)
            except Exception as exc:
                print(
                    f"notification-history: failed to decode notification: {exc}",
                    file=sys.stderr,
                    flush=True,
                )
                return dbus.lowlevel.HANDLER_RESULT_HANDLED
            if len(args) < 5 or not (
                isinstance(args[0], str)
                and isinstance(args[3], str)
                and isinstance(args[4], str)
            ):
                return dbus.lowlevel.HANDLER_RESULT_HANDLED
            app_name = str(args[0])
            summary = str(args[3])
            body = str(args[4])
            timestamp_us = time.time_ns() // 1000
            try:
                conn.execute("BEGIN IMMEDIATE;")
                conn.execute(
                    "INSERT INTO notifications(timestamp_us, app_name, summary, body) "
                    "VALUES (?, ?, ?, ?);",
                    (timestamp_us, app_name, summary, body),
                )
                conn.execute(pruning_sql, (max_entries,))
                conn.execute("COMMIT;")
            except sqlite3.Error as exc:
                try:
                    conn.execute("ROLLBACK;")
                except sqlite3.Error:
                    pass
                print(
                    f"notification-history: sqlite error: {exc}",
                    file=sys.stderr,
                    flush=True,
                )
            return dbus.lowlevel.HANDLER_RESULT_HANDLED

        bus.add_message_filter(handle_message)

        def stop_loop():
            loop.quit()
            return False

        GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGTERM, stop_loop)
        GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGINT, stop_loop)

        loop.run()
    finally:
        if bus is not None:
            bus.close()
        if conn is not None:
            conn.close()
        lock_file.close()


if __name__ == "__main__":
    main()
