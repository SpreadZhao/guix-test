#!/usr/bin/env bash
set -euo pipefail

camera_device="${SPREADCONFIG_CAMERA_DEVICE-/dev/video0}"
if [[ -z $camera_device ]]; then
  for candidate in /dev/video*; do
    if [[ -c $candidate ]]; then
      camera_device="$candidate"
      break
    fi
  done
elif [[ $camera_device != /* ]]; then
  camera_device="/dev/$camera_device"
fi

if [[ ! -c $camera_device ]]; then
  printf 'camera: no camera device available (%s); set SPREADCONFIG_CAMERA_DEVICE\n' \
    "${camera_device:-/dev/video*}" >&2
  exit 1
fi

exec mpv "$camera_device" "$@"
