#!/usr/bin/env bash
set -euo pipefail

export XDG_CURRENT_DESKTOP=sway
export XDG_SESSION_TYPE=wayland
export XDG_SESSION_DESKTOP=sway

ensure_user_shepherd() {
  if ! herd status >/dev/null 2>&1 && [[ -x "$HOME/.guix-home/on-first-login" ]]; then
    "$HOME/.guix-home/on-first-login" || true
  fi
}

if [[ ${1:-} == --startup ]]; then
  export DISPLAY="${DISPLAY:-:0}"
  ensure_user_shepherd
  herd start dbus >/dev/null 2>&1 || true
  dbus-update-activation-environment \
    WAYLAND_DISPLAY \
    DISPLAY \
    SWAYSOCK \
    XDG_CURRENT_DESKTOP \
    XDG_SESSION_TYPE \
    XDG_SESSION_DESKTOP \
    XCURSOR_THEME \
    XCURSOR_SIZE \
    XCURSOR_PATH \
    PATH || true
  herd stop sway-session >/dev/null 2>&1 || true
  if herd start sway-session "${WAYLAND_DISPLAY:-}" "$DISPLAY" "${SWAYSOCK:-}"; then
    herd start xwayland-satellite || true
    herd start foot-server || true
    herd start sworkstyle || true
  fi
  swaymsg "output * power on" >/dev/null 2>&1 || true
  exit 0
fi

# Source Guix Home session variables when launched outside a login shell.
if [[ ":$PATH:" != *":$HOME/.guix-home/profile/bin:"* && -f "$HOME/.guix-home/setup-environment" ]]; then
  # shellcheck disable=SC2034 # Read by setup-environment.
  HOME_ENVIRONMENT="$HOME/.guix-home"
  set +u
  # shellcheck source=/dev/null
  source "$HOME/.guix-home/setup-environment"
  set -u
  unset HOME_ENVIRONMENT
fi

ensure_user_shepherd

compositor_pid=
# shellcheck disable=SC2329 # Invoked by the EXIT trap.
cleanup() {
  herd stop sway-session >/dev/null 2>&1 || true
  if [[ -n $compositor_pid ]]; then
    kill "$compositor_pid" 2>/dev/null || true
    wait "$compositor_pid" 2>/dev/null || true
  fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP

sway "$@" &
compositor_pid=$!
if wait "$compositor_pid"; then
  result=0
else
  result=$?
fi
compositor_pid=
exit "$result"
