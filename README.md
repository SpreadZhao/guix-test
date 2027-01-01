# guix-test

QEMU/KVM testbed and GNU Guix + Nonguix migration repository. See [HANDOFF.md](HANDOFF.md) for current state and constraints, and [PLAN.md](PLAN.md) for the stage-by-stage architecture.

## Layout

- `flake.nix`, `scripts/vm-*`, `scripts/guest-install.sh`: Host NixOS VM harness (`qemu`, OVMF UEFI, SSH/snapshot helpers). Local VM disks, ISOs, and SSH keys live under `vm/` (gitignored).
- `spreadconfig/`: Pure GNU Guix configuration repository (mounted inside the VM at `~/workspaces/spreadconfig` via 9p, with no Nix or host VM files).
  - `channels.scm`: Pinned `guix`, `nonguix`, and `sops-guix` channels.
  - `hosts/vm/system.scm`: QEMU/KVM VM entrypoint inheriting `(spread system)` and attaching Guix Home via `guix-home-service-type`.
  - `hosts/thinkbook/{system.scm,sway/host.conf}`: Bare-metal Lenovo ThinkBook (AMD CPU + AMD iGPU, ROCm OpenCL, LACT, TLP conservation mode, Bluetooth).
  - `hosts/zephyrus-m16/{system.scm,gaomon.scm,sway/host.conf}`: Bare-metal ASUS ROG Zephyrus M16 (Intel CPU + Intel iGPU / NVIDIA RTX 3060 Mobile hybrid via Nonguix `replace-mesa` and `nvidia-service-type`, Intel VA-API, TLP, Bluetooth, GAOMON M5 V2 tablet, `nvtop`, `ryubing`).
  - `spread/`: Feature-oriented modules (`<feature>/{home,system}.scm` + assets) and self-maintained packages under `spread/packages/`.
  - `secrets/` + `.sops.yaml`: VM-only dummy SOPS/age test fixtures (`shared-age-key.age` passphrase `1`); replace with real secrets before bare-metal use.
  - `manifest.scm` + `.envrc`: Pure Guix `direnv` devShell (`use guix -m manifest.scm`).
  - `scripts/guix/sgs`: Guest system and agents wrapper (`build`, `dry-run`, `reconfigure`, `pull`, `generations`, `describe`, `agents {build|dry-run|switch|generations|roll-back}`).
  - `scripts/guix/sops-key`: `init` decrypts `secrets/shared-age-key.age` to `/var/lib/spreadconfig/age/key.txt` (`root:root 0600`) and starts `sops-secrets`; `edit [FILE]` runs `sops edit` as the current user.

## Reproduce on another NixOS host

```sh
git clone https://github.com/SpreadZhao/guix-test.git
cd guix-test
direnv allow
vm-setup
```

1. Boot the Guix 1.5.0 Live ISO with `vm-install`.
2. In the ISO console (`tty3`), enable root SSH and run the automated installer:
   ```sh
   mkdir -p /host && mount -t 9p -o trans=virtio,version=9p2000.L host-repo /host
   bash /host/scripts/guest-install.sh --enable-ssh
   ```
   Then run the installer from the host (or run `bash /host/scripts/guest-install.sh` directly in the ISO console):
   ```sh
   vm-ssh --root 'bash /host/scripts/guest-install.sh'
   ```
   Set `SUBSTITUTE_URLS`, `EXTRA_SIGNING_KEY`, and optionally `PROXY_URL=""` to install from a local `guix publish` mirror without the SLIRP proxy. Set `VM_DISK_PATH`, `VM_OVMF_VARS`, `VM_QMP_SOCK`, and `VM_SSH_PORT` to test on a separate blank disk without touching `vm/disk.qcow2`.
3. Power off the installer and start the installed VM:
   ```sh
   vm-run
   ```
   Log in at `tuigreet` on VT1 (`spreadzhao`, password `1`) to start `sway`, or connect over passwordless `vm-ssh`:
   ```sh
   sgs pull
   cd ~/workspaces/spreadconfig && direnv allow
   sops-key init   # VM fixture passphrase: 1
   sgs agents switch
   nvim --headless "+Lazy! restore" +qa
   guix shell -L ~/workspaces/spreadconfig \
     -e '(@ (gnu packages commencement) gcc-toolchain)' \
     -e '(@ (spread packages tree-sitter-cli) tree-sitter-cli)' -- \
     nvim --headless -c 'lua require("spread.treesitter").sync()' +qa
   ```

## Bare-metal cutover (`thinkbook` / `zephyrus-m16`)

1. Prepare secrets and verify partitions:
   - Replace the VM-only fixtures in `spreadconfig/secrets/` and `.sops.yaml` with real secrets and your encrypted age key.
   - Check target partition UUIDs with `lsblk -f` against `spreadconfig/hosts/<host>/system.scm` (both hosts mount the EFI System Partition at `/boot/efi`, and `zephyrus-m16` mounts `/data` with `mount-may-fail? #t`).
2. Install from the Guix 1.5.0 Live ISO:
   - Mount target `/` at `/mnt` and the ESP at `/mnt/boot/efi`, run `herd start cow-store /mnt`, configure network/proxy if needed, authorize the Nonguix substitute key, and run:
     ```sh
     guix time-machine -C spreadconfig/channels.scm \
       --substitute-urls="https://cache-cdn.guix.moe https://substitutes.nonguix.org https://ci.guix.gnu.org" -- \
       system -L spreadconfig init spreadconfig/hosts/<host>/system.scm /mnt \
       --substitute-urls="https://cache-cdn.guix.moe https://substitutes.nonguix.org https://ci.guix.gnu.org"
     ```
3. Complete first boot on bare metal:
   - Switch to `tty2`, log in as `root`, and set passwords for `root` and `spreadzhao` with `passwd` (neither bare-metal host sets a password).
   - Clone or copy `spreadconfig` to `~/workspaces/spreadconfig` so `repo-link` targets and `sgs` resolve.
   - Log in at `tuigreet` on `tty1` into `sway` (which starts `clash-verge` on `http://127.0.0.1:7897`), then run the post-install commands above (`sgs pull`, `direnv allow`, `sops-key init`, `sgs agents switch`, and Neovim `Lazy! restore` + `treesitter.sync()`).
   - Both bare-metal hosts configure `guix-daemon` and the user shell to use `http://127.0.0.1:7897`. Ensure `clash-verge` is running before `sgs pull` or `sgs reconfigure`, or bypass the proxy temporarily from a TTY with `sudo herd set-http-proxy guix-daemon ""` and `unset http_proxy https_proxy HTTP_PROXY HTTPS_PROXY`.
