# guix-test

QEMU/KVM testbed and incremental GNU Guix + Nonguix migration repository. See [HANDOFF.md](HANDOFF.md) for current state, constraints, and next steps, and [PLAN.md](PLAN.md) for the stage-by-stage roadmap.

## Layout

- `flake.nix`, `scripts/vm-*`, `scripts/guest-install.sh`: Host NixOS VM harness (`qemu`, OVMF UEFI, SSH/snapshot helpers). Local VM disks, ISOs, and SSH keys live under `vm/` (gitignored).
- `spreadconfig/`: Pure GNU Guix configuration repository (mounted inside the VM at `~/workspaces/spreadconfig` via 9p, with no Nix or host VM files).
  - `channels.scm`: Pinned `guix`, `nonguix`, and `sops-guix` channels.
  - `hosts/vm/system.scm`: VM host entrypoint inheriting `(spread system)` and attaching Guix Home via `guix-home-service-type`.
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
2. In the ISO console, enable root SSH and run the automated installer:
   ```sh
   mkdir -p /host && mount -t 9p -o trans=virtio,version=9p2000.L host-repo /host
   bash /host/scripts/guest-install.sh --enable-ssh
   ```
   Then run the installer from the host (or run `bash /host/scripts/guest-install.sh` directly in the ISO console):
   ```sh
   vm-ssh --root 'bash /host/scripts/guest-install.sh'
   ```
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
