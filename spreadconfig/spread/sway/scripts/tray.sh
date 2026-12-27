#!/usr/bin/env bash
set -euo pipefail

helper="${SWAY_TRAY_HELPER:-$HOME/.local/libexec/sway-tray}"
if [[ ! -x $helper ]]; then
  printf 'tray.sh: helper not found: %s\n' "$helper" >&2
  exit 1
fi
exec "$helper" "$@"
