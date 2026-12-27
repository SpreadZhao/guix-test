#!/usr/bin/env bash
set -euo pipefail

herd enable swayidle >/dev/null 2>&1 || true
herd start swayidle >/dev/null 2>&1 || true
swaylock -f
# Reduce wakeups caused by releasing the shortcut.
sleep 0.5
exec herd trigger-idle swayidle
