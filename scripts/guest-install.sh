#!/usr/bin/env bash
set -euo pipefail

# Run inside the Guix 1.5.0 Live ISO as root to install the minimal Nonguix UEFI VM.
DISK="${TARGET_DISK:-/dev/vda}"
HOST_REPO="${HOST_REPO:-/host}"
CONFIG_DIR="${CONFIG_DIR:-$HOST_REPO/spreadconfig}"
PROXY_URL="${PROXY_URL-http://10.0.2.2:7897}"
SUBSTITUTE_URLS="${SUBSTITUTE_URLS:-https://cache-cdn.guix.moe https://substitutes.nonguix.org https://ci.guix.gnu.org https://bordeaux.guix.gnu.org}"
EXTRA_SIGNING_KEY="${EXTRA_SIGNING_KEY:-}"

if [[ "${1:-}" == "--enable-ssh" ]]; then
  mkdir -p "$HOST_REPO" /root/.ssh
  mountpoint -q "$HOST_REPO" || mount -t 9p -o trans=virtio,version=9p2000.L host-repo "$HOST_REPO"
  cp "$HOST_REPO/vm/id_ed25519.pub" /root/.ssh/authorized_keys
  chmod 700 /root/.ssh
  chmod 600 /root/.ssh/authorized_keys
  herd start ssh-daemon
  exit 0
fi

if [[ "$(id -u)" -ne 0 ]]; then
  echo "error: must run as root inside the Guix Live ISO" >&2
  exit 1
fi

if [[ ! -d /sys/firmware/efi ]]; then
  echo "error: UEFI mode not detected (/sys/firmware/efi missing)" >&2
  exit 1
fi

if [[ ! -b "$DISK" ]]; then
  echo "error: target block device $DISK not found" >&2
  exit 1
fi

if [[ ! -f "$CONFIG_DIR/channels.scm" || ! -f "$CONFIG_DIR/hosts/vm/system.scm" ]]; then
  echo "error: Guix spreadconfig repo not found at $CONFIG_DIR" >&2
  exit 1
fi

if [[ ! -f "$HOST_REPO/vm/id_ed25519.pub" ]]; then
  echo "error: $HOST_REPO/vm/id_ed25519.pub missing" >&2
  exit 1
fi

if [[ -n "$EXTRA_SIGNING_KEY" && ! -f "$EXTRA_SIGNING_KEY" ]]; then
  echo "error: extra signing key $EXTRA_SIGNING_KEY not found" >&2
  exit 1
fi

echo "==> Partitioning $DISK (GPT: 1GiB ESP + ext4 root)"
parted -s "$DISK" \
  mklabel gpt \
  mkpart ESP fat32 1MiB 1025MiB \
  set 1 esp on \
  mkpart primary ext4 1025MiB 100%

udevadm settle || sleep 2

mkfs.fat -F 32 -n GUIX-EFI "${DISK}1"
mkfs.ext4 -F -L guix-root "${DISK}2"

echo "==> Mounting target filesystems under /mnt"
mount "${DISK}2" /mnt
mkdir -p /mnt/boot/efi
mount "${DISK}1" /mnt/boot/efi

echo "==> Starting cow-store on /mnt"
herd start cow-store /mnt

if [[ -n "$PROXY_URL" ]]; then
  echo "==> Configuring proxy ($PROXY_URL) for shell and guix-daemon"
  export http_proxy="$PROXY_URL"
  export https_proxy="$PROXY_URL"
  export HTTP_PROXY="$PROXY_URL"
  export HTTPS_PROXY="$PROXY_URL"
  herd set-http-proxy guix-daemon "$PROXY_URL"
fi

echo "==> Authorizing Nonguix substitute signing key"
guix archive --authorize <<'EOF'
(public-key
 (ecc
  (curve Ed25519)
  (q #C1FD53E5D4CE971933EC50C9F307AE2171A2D3B52C804642A7A35F84F3A4EA98#)))
EOF

if [[ -n "$EXTRA_SIGNING_KEY" ]]; then
  echo "==> Authorizing extra substitute signing key ($EXTRA_SIGNING_KEY)"
  guix archive --authorize <"$EXTRA_SIGNING_KEY"
fi

echo "==> Installing minimal Nonguix system via pinned channels.scm"
guix time-machine \
  -C "$CONFIG_DIR/channels.scm" \
  --substitute-urls="$SUBSTITUTE_URLS" -- \
  system -L "$CONFIG_DIR" init \
  "$CONFIG_DIR/hosts/vm/system.scm" \
  /mnt \
  --substitute-urls="$SUBSTITUTE_URLS"

sync
echo "==> Installation complete. Ready to poweroff and boot installed VM."
