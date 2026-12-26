# Guix Migration Plan

Incremental migration from NixOS + Home Manager (`SpreadZhao/spreadconfig`) to a pure GNU Guix + Nonguix system, developed and verified inside a UEFI QEMU/KVM VM before bare-metal cutover on `thinkbook` (AMD CPU + AMD iGPU).

## Architectural decisions

- **Pure Guix + Nonguix**: No Nix or Flatpak hybrid inside the guest. Uses Nonguix `linux-lts` (`6.18.68`), ConnMan networking, and `elogind`.
- **Unified system + Home lifecycle**: Guix Home is always attached to `operating-system` via `guix-home-service-type`, so `sgs reconfigure` switches and rolls back system and Home together.
- **Feature-oriented layout (zero custom framework)**:
  - `spreadconfig/spread/<feature>/{home,system}.scm` + co-located configs/scripts.
  - `spreadconfig/spread/packages/<pkg>.scm` for self-maintained upstream binary/custom packages (`duf`, `lazygit`, `neovim`, `tree-sitter-cli`, `codex`, `claude-code`, `antigravity-cli`).
  - `spreadconfig/hosts/<host>/system.scm` inherits `(spread system)` directly via standard Guix `(operating-system (inherit %base-spread-system) ...)` and `modify-services`.
- **Three-tier file boundary** (`spreadconfig/spread/files.scm`):
  1. `repo-link`: pure user dotfiles and scripts with no store/theme interpolation (hot-edit without `reconfigure`).
  2. `template-file`: single-pass `@KEY@` UTF-8 templates injecting `(spread theme)` colors or `/gnu/store` paths (immutable, rolls back with generations; `shell-quote` / `toml-string` helpers included).
  3. `local-file`: system, early-boot, or privileged files (`/etc/*`, SSH keys, PAM, udev).
- **Zero global compilers, LSPs, or formatters**: Language toolchains live in per-project Guix devShells via cached `direnv` `use_guix` (`manifest.scm` + `.envrc`). Guix installs `neovim` in Home and supplies `tree-sitter-cli` on demand in a temporary `guix shell`. `lazy.nvim` (`lazy-lock.json`) manages plugins, `nvim-treesitter` installs parsers and queries under `~/.local/share/nvim/site/`, and `blink.cmp` uses its prebuilt fuzzy matcher.
- **Host/guest isolation**: Host NixOS QEMU tooling (`flake.nix`, `scripts/vm-*`, `vm/`) stays at the repository root; 9p mounts only `spreadconfig/` to `~/workspaces/spreadconfig` inside the VM.

## Stages

### Stage 0: Minimal UEFI Nonguix VM (Done)
- Host Nix devShell (`qemu`, OVMF UEFI, `socat`, `openssh`, `gpg`) and VM helper scripts (`vm-setup`, `vm-install`, `vm-run`, `vm-ssh`, `vm-snapshot`).
- Single graphical display mode (`virtio-vga-gl` + `sdl,gl=on`, `1440x900` 16:10 integer scale, `consoleblank=0`) showing UEFI, GRUB, verbose boot, and `tty1`.
- Automated GPT UEFI installer (`scripts/guest-install.sh`) pinned to `spreadconfig/channels.scm`.

### Stage 1a: System + Home baseline and shell core (Done)
- `(spread system)` + `(spread home)` + `guix-home-service-type` + `sgs` wrapper.
- ConnMan, `elogind`, `ncurses`, OpenSSH, Nonguix substitute setup (`cache-cdn.guix.moe` + `%nonguix-substitute-urls`).
- `zsh` (`init.zsh` template + `custom.zsh` repo-link), `starship`, `tmux`, `git`, shared `(spread theme)` palette, and hardened `(spread files)`.
- `shepherd-detach-stdio` one-shot user service working around upstream `home-shepherd` leaving fd 1/2 open on non-interactive SSH logins.

### Stage 1b: Daily CLI, Guix devShell, and pure Lua Neovim (Done)
- **1b-1 (CLI + DevShell)**:
  - Prebuilt CLI packages (`ripgrep`, `fd`, `eza`, `zoxide`, `du-dust`, `jq`, `less`, `diff-so-fancy`, `file`, `bat`, `btop`, `direnv`, `fzf`, `fzf-tab`, `lf`), shared `spread-preview-file`, and self-maintained static binaries (`lazygit 0.68.0`, `duf 0.9.1`).
  - Cached `direnv` `use_guix` (`spread/direnv/direnvrc`) with `.direnv/guix/profile` GC root and `GUIX_ENVIRONMENT` Starship integration.
  - Pure Guix `spreadconfig/` split with its own `manifest.scm` (`shfmt`, `shellcheck`, `lua-language-server`) and `.envrc`.
- **1b-2 (Neovim)**:
  - Self-maintained `neovim 0.13.0` (`binary-build-system`, installed in Home) and `tree-sitter-cli 0.27.3` (`binary-build-system`, pulled on demand via `guix shell`).
  - Pure Lua port of `nixvim` under `spread/neovim/config/` linked via `repo-link`, with `lazy-lock.json` tracked in Git (24 plugins; `image.nvim` deferred to Stage 3/4).
  - `require("spread.treesitter").sync()` syncs Tree-sitter parsers and queries for the 37 configured languages (plus required dependencies) into `~/.local/share/nvim/site/` inside a temporary `guix shell` (`gcc-toolchain` and `tree-sitter-cli`); `blink.cmp` uses its prebuilt Rust `.so`.
  - Verified devShell-only LSP (`lua_ls`, `yamlls` function `cmd` support) and formatter (`shfmt`) auto-activation.

### Stage 1c: Independent agents profile (Done)
- Packaged `codex` (`0.180.0`, static musl with completions), `claude-code` (`2.1.358`, bare CLI), and `antigravity-cli` (`1.6.5`, installed as `agy`) under `spreadconfig/spread/packages/`.
- Added an independent Guix profile (`$SPREADCONFIG_AGENTS_PROFILE`) managed via `sgs agents build|dry-run|switch|generations|roll-back`, with post-switch restart hooks for running `agy` shared servers and `codex` app-server daemons.
- Exposed per-account Home wrappers (`codex-{spreadzhao,supazodiac}`, `agy-{spreadzhao,supazodiac}`) and bare `claude` under `~/.local/bin`; raw `codex` and `agy` stay off `PATH`.
- Seeded `codex` `config.toml` and `antigravity` `settings.json` (`sharedServer: "auto-start"`, no background user service) once per account profile via `home-activation-service-type` so later runtime edits are preserved. `claude` configuration stays deferred to Stage 2 secrets.

### Stage 2: Secrets and Shepherd service governance (Next)
- Adopt `sops-guix` + `age` (`/var/lib/sops-nix/key.txt` or `/var/lib/spreadconfig/age/key.txt`) for runtime secret templates (`gh-hosts.yml`, `claude-settings.json`).
  - Constraint: `sops-guix` decrypts after boot, unlike `sops-nix`'s `neededForUsers`; keep login passwords managed via `passwd` rather than `neededForUsers`.
- Migrate `gnupg`, `gpg-agent`, and `pass`.
- Inspect Shepherd dependencies (`guix system shepherd-graph`) and plan `libsystemd` removal or replacement for `sni-watcher`, `pass-secret-portal`, and `psst-auth`.

### Stage 3: Wayland desktop (`spread-dwl`)
- System services: `greetd`, `pipewire` + `wireplumber`, user D-Bus session, `xdg-desktop-portal` (+ `wlr`/`gtk`).
- Custom packages under `spread/packages/`: `spread-dwl`, `spread-slstatus`, and `xwayland-satellite` (with the 2 custom patches from Nix `spreadconfig`).
- User Shepherd session orchestration: `dwl-session`, `kanshi`, `fnott`, `swayidle`, `sni-watcher`, `pass-secret-portal`, clipboard history.
- Terminal and launcher stack: `foot`, `fuzzel`, `fnott`, `swaylock`, `swayidle`, `kanshi`, fonts, GTK/darkman.
- Upgrade `lf` (`footclient`, `wl-copy`, `gio trash`, desktop entry) and `spread-preview-file` (`chafa`, `ffmpegthumbnailer`, `pdftoppm`, `imagemagick`).

### Stage 4: Input method and desktop applications
- Input method: `fcitx5`, `fcitx5-rime` (`rime-ice`), `fcitx5-mozc`, `textbridge`.
- Network & browsers: `clash-verge-rev`, `ungoogled-chromium`, `nyxt`.
- Media & editor GUI extras: `mpv`, `image.nvim` (+ `imagemagick`).
- Proprietary / closed-source apps (`wechat`, `feishu`, etc.) via `binary-build-system` or FHS containers.

### Stage 5: Bare-metal dry run and `thinkbook` cutover
- Run a clean from-scratch UEFI install in a blank test VM (optionally served by local `guix publish`) to verify full reproducibility.
- Add `spreadconfig/hosts/thinkbook/system.scm` (full `linux-firmware`, AMD iGPU + LACT, ConnMan Wi-Fi, Bluetooth, backlight, suspend/resume, multi-monitor `kanshi`, dual-boot ESP).

## Operational notes for resuming on another machine

- **Proxy**: `spreadconfig/hosts/vm/system.scm` defaults `%vm-proxy` to `http://10.0.2.2:7897` (QEMU SLIRP host proxy). Update or set to `#f` if the other machine does not expose a proxy on port `7897`.
- **Substitutes**: Primary fast mirror is `https://cache-cdn.guix.moe`. If `bordeaux.guix.gnu.org` is slow at peak hours, pass `--substitute-urls="https://cache-cdn.guix.moe https://ci.guix.gnu.org https://substitutes.nonguix.org"` to `sgs build` / `sgs reconfigure`. Avoid SJTU mirror (returns HTML redirects).
- **Channel bumps**: `spreadconfig/channels.scm` is pinned to a commit where Nonguix Cuirass has cached `linux-lts` substitutes. Always check Nonguix Cuirass and run `sgs dry-run` before bumping channels or adding large packages.
- **Snapshots**: Take `vm-snapshot create <tag>` while the VM is cleanly halted (`sudo /run/current-system/profile/sbin/halt`) before major stages.
