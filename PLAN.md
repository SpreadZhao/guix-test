# Guix Migration Plan

Incremental migration from NixOS + Home Manager (`SpreadZhao/spreadconfig`) to a pure GNU Guix + Nonguix system, developed and verified inside a UEFI QEMU/KVM VM before bare-metal cutover on `thinkbook` and `zephyrus-m16`.

## Architectural decisions

- **Pure Guix + Nonguix**: No Nix or Flatpak hybrid inside the guest. Uses Nonguix `linux-lts` (`6.18.68`), ConnMan networking, and `elogind`.
- **Unified system + Home lifecycle**: Guix Home is always attached to `operating-system` via `guix-home-service-type`, so `sgs reconfigure` switches and rolls back system and Home together.
- **Feature-oriented layout (zero custom framework)**:
  - `spreadconfig/spread/<feature>/{home,system}.scm` + co-located configs/scripts.
  - `spreadconfig/spread/packages/<pkg>.scm` for self-maintained upstream binary/custom packages (`duf`, `lazygit`, `neovim`, `tree-sitter-cli`, `codex`, `claude-code`, `antigravity-cli`, `sworkstyle`, `tmux-plugins`, `wayfreeze`, `shmooz`, `filemanager-dbus`, `sni-watcher`, `pass-secret-portal`, `pass-secret-service`, `psst-auth`, `rime-ice`, `textbridge`, `bluetui`, `go-mtpfs`, `scrcpy`, `bili23-downloader`, `rnote`, `clash-verge-rev`, `nyxt`, `wechat`, `feishu`, `wemeet`, `waydroid`, `nvtop`, `lact`, `ryubing`, `input-remapper`).
  - `spreadconfig/hosts/<host>/system.scm` inherits `(spread system)` directly via standard Guix `(operating-system (inherit %base-spread-system) ...)` and `modify-services`.
- **Three-tier file boundary** (`spreadconfig/spread/files.scm`):
  1. `repo-link`: pure user dotfiles and scripts with no store/theme interpolation (hot-edit without `reconfigure`).
  2. `template-file`: single-pass `@KEY@` UTF-8 templates injecting `(spread theme)` colors or `/gnu/store` paths (immutable, rolls back with generations; `shell-quote` / `toml-string` helpers included).
  3. `local-file`: system, early-boot, or privileged files (`/etc/*`, SSH keys, PAM, udev).
- **Runtime secrets (`sops-guix` + `age`)**: Root's Shepherd decrypts structured subtrees from `spreadconfig/secrets/secrets.yaml` directly into `/run/secrets/` (`ramfs`, `0400`) without a template layer. The master age identity lives outside `/gnu/store` at `/var/lib/spreadconfig/age/key.txt` (`root:root 0600`, provisioned once via `sops-key init`) so unprivileged user processes cannot read it.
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
  - Pure Lua port of `nixvim` under `spread/neovim/config/` linked via `repo-link`, with `lazy-lock.json` tracked in Git (25 plugins, including `image.nvim` added in Stage 4b-1).
  - `require("spread.treesitter").sync()` syncs Tree-sitter parsers and queries for the 37 configured languages (plus required dependencies) into `~/.local/share/nvim/site/` inside a temporary `guix shell` (`gcc-toolchain` and `tree-sitter-cli`); `blink.cmp` uses its prebuilt Rust `.so`.
  - Verified devShell-only LSP (`lua_ls`, `yamlls` function `cmd` support) and formatter (`shfmt`) auto-activation.

### Stage 1c: Independent agents profile (Done)
- Packaged `codex` (`0.180.0`, static musl with completions), `claude-code` (`2.1.358`, bare CLI), and `antigravity-cli` (`1.6.5`, installed as `agy`) under `spreadconfig/spread/packages/`.
- Added an independent Guix profile (`$SPREADCONFIG_AGENTS_PROFILE`) managed via `sgs agents build|dry-run|switch|generations|roll-back`, with post-switch restart hooks for running `agy` shared servers and `codex` app-server daemons.
- Exposed per-account Home wrappers (`codex-{spreadzhao,supazodiac}`, `agy-{spreadzhao,supazodiac}`) and bare `claude` under `~/.local/bin`; raw `codex` and `agy` stay off `PATH`. Interactive `agy-{spreadzhao,supazodiac}` sessions start per-profile `antigravity-remote-control-{spreadzhao,supazodiac}` user Shepherd services on demand once OAuth credentials exist, and `sgs agents switch` leaves running `remote-control` servers for manual restart.
- Seeded `codex` `config.toml` and `antigravity` `settings.json` once per account profile via `home-activation-service-type` so later runtime edits are preserved. `claude` runs without seeded configuration.

### Stage 2: Secrets, GPG/Pass, and Shepherd governance (Done)
- Added pinned `sops-guix` channel (`c304585`), system `sops-secrets-service-type` (`spread/secrets/system.scm`) decrypting `gh-hosts` to `/run/secrets/gh-hosts` on `ramfs`, and `age`, `sops`, and `ssh-to-age` in Home (`spread/secrets/home.scm`).
- Added `scripts/guix/sops-key`: `sops-key init [--root /mnt]` decrypts `secrets/shared-age-key.age` in `/dev/shm`, verifies it against `secrets/secrets.yaml`, installs `/var/lib/spreadconfig/age/key.txt` (`root:root 0600`), and starts `sops-secrets`; `sops-key edit [FILE]` copies the installed key into `/dev/shm` so `sops edit` runs as the current user (preserving Neovim config and file ownership). Set `SUDO_EDITOR=nvim` in `spread/neovim/home.scm` so `sudoedit` (`se`) also uses Neovim.
  - Constraint: `sops-guix` decrypts after `user-processes`, so login passwords stay managed via `passwd` rather than `neededForUsers`. Missing `/var/lib/spreadconfig/age/key.txt` fails only `sops-secret-*` without blocking `sgs reconfigure` or login.
  - Repository `secrets/` holds VM-only dummy test fixtures (passphrase `1`); `claude` remains unconfigured.
- Migrated `github-cli` (`spread/gh/home.scm`, repo-linked `config.yml` and out-of-store `hosts.yml` symlink to `/run/secrets/gh-hosts`), `gnupg` + `home-gpg-agent-service-type` (`spread/gnupg/home.scm`, `pinentry-tty` for headless/TTY sessions and `GPG_TTY` in interactive `zsh`), `password-store` (`spread/pass/home.scm`), and `git` `[diff "gpg"]` textconv.
- Audited `guix system shepherd-graph` and Stage 3 `libsystemd` dependencies:
  - System graph shows `file-system-/run/secrets -> sops-secret-gh-hosts -> sops-secrets` and `user-homes -> vm-workspaces-dir -> 9p mount` ordering.
  - Guix `elogind 257.14` provides `libelogind.pc` (`-I.../include/elogind -lelogind`) exporting `sd_bus_*` (306 symbols) and `sd_event_*` (82 symbols), so both `sni-watcher` (`sd-bus.h`) and `pass-secret-portal` (`sd-bus.h` + `sd-event.h`) can compile against `libelogind` directly in Stage 3 without rewriting their event loops.
  - `psst-polkit-agent` links against `libsystemd.so.0` (`sd_pid_get_*`/`sd_uid_get_display`, satisfied by `libelogind.so.0`), while `psst-pinentry` has no `libsystemd` dependency; `pass-secret-service` is a Python D-Bus service.

### Stage 3: Wayland desktop (`sway`) (Done)
- **3a (Core compositor and graphical baseline, Done)**:
  - System layer: `greetd` + `tuigreet` on VT1 (`spread/greetd/system.scm`, removing `tty1` `mingetty` and stripping `greetd-service-type`'s redundant `pam_mount.so` so `elogind` alone manages `/run/user/<uid>`), `swaylock` PAM (`spread/swaylock/system.scm`), `@audio` `pam-limits-service-type`, and `sway.desktop` registration (`spread/sway/system.scm`).
  - Packages: upstream Guix `sway 1.12`, `i3status-rust 0.33.2`, `xwayland-satellite 0.8.3`, and self-maintained `sworkstyle 1.4.0` (`spread/packages/sworkstyle.scm` + `spread/packages/rust-crates.scm`, built with `cargo-build-system`).
  - Home layer: `home-dbus-service-type`, `home-pipewire-service-type`, `xdg-desktop-portal` (`wlr`/`gtk`, `spread/desktop/home.scm`), `sway` (`spread/sway/home.scm`, repo-linked `config`, `host.conf`, `i3status-rust/config.toml` with click-to-toggle clock via `custom` `cycle` for Guix `0.33.2`, `sworkstyle/config.toml`, and `toggle_output.sh` + `Toggle Monitor` desktop entry), `foot` (`foot --server` + `footclient`), `fuzzel`, `wl-clipboard` (`copy-file`), Noto-only + Symbols Nerd Font stack (`spread/fonts/home.scm`), and `sway-session` user Shepherd coordination (`herd stop sway-session` stops dependent graphical daemons on logout).
  - CLI and desktop-helper parity: `tmux` plugins (`vim-tmux-navigator`, `tmux-fzf`, `prefix-highlight`), `scrollback.lua` (`lazy.nvim`), `tmux_attach.sh` + desktop entry, and on-demand `agent-notify` user Shepherd service; `git-ai-commit` + `lazygit` custom command; `fzf-popup`; `pmenu` + desktop entry; and Zsh `foot` title + `vi-yank-wlclip`.
- **3b (Desktop daemons and tool upgrades, Done)**:
  - Notifications: `fnott` + `clear_notifications.desktop`, `notification-history` SQLite store (`python-dbus` `BecomeMonitor` listener replacing `busctl` under Shepherd).
  - Locking and idle: `swaylock` (`spread/swaylock/home.scm`), `swayidle` Shepherd service (`trigger-idle` SIGUSR1 action + `elogind` `before-sleep`/`after-resume`), `sway_lock.sh`, and `lock_policy.sh` (`Screen Timeout`).
  - Theme, portals, and session helpers: `darkman` (`Settings=darkman`), GTK 3/4 dark settings, Adwaita cursor, `dconf`, Qt portal env vars, `xdg-user-dirs`, per-module `home-mimeapps-service-type`, `loginctl` power desktop entries, and `Change Audio Device` (dropped unused `xdg-desktop-portal-gtk`).
  - Clipboard history, screenshots, and viewer: `cliphist` (`cliphist-text` / `cliphist-image` watchers + `clipboard_history.sh`), `grim`, `slurp`, `wayfreeze`, `swappy` (replacing `satty`), `swayimg` (Noto Sans Mono), `tesseract-ocr` (`chi_sim+eng`), `brightnessctl`, and `shmooz`.
  - File manager, previewer, and editor integration: `lf` with `trash-cli` (`trash-put`), `lf.desktop`, `xdg-desktop-portal-termfilechooser` (`FileChooser=termfilechooser`), and `org-freedesktop-filemanager1-common` (`libelogind`); `spread-preview-file` backed by `chafa`, `ffmpegthumbnailer`, `poppler`, `imagemagick`, `7zip`, `unzip`, `unrar`; and `org.neovim.nvim.desktop` with text MIME defaults.
- **3c (Tray, Secret Service, and graphical auth, Done)**:
  - Tray: `sni-watcher` (`spread/packages/sni-watcher.scm`, compiled against `libelogind`) under user Shepherd (`sway-session`) and `tray.sh` / `tray.py` (isolated `python-dbus` Fuzzel menu replacing `busctl`).
  - Secret Service and portal: `pass-secret-service` (`spread/packages/pass-secret-service.scm`, with `python-dbus-next` and `python-pypass`, run under user Shepherd `sway-session` when `~/.password-store/.gpg-id` exists) and `pass-secret-portal` (`spread/packages/pass-secret-portal.scm`, compiled against `libelogind`, wired to `Secret=pass-secret-portal` in `portals.conf`).
  - Graphical authentication: `psst-auth` (`spread/packages/psst-auth.scm`, official `v0.2.0` binary retargeted from `libsystemd.so.0` to `libelogind.so.0`), `psst-polkit-agent` Shepherd service, themed `psst/theme.kdl`, `mesa` in `spread/desktop/home.scm` for Vulkan ICD discovery, and `psst-pinentry` replacing `pinentry-tty` in `spread/gnupg/home.scm`.

### Stage 4: Input method and desktop applications (Done)
- **4a (Input method, Done)**:
  - Packaged `rime-ice` (`2026.06.30`, patching `pin_cand_filter.lua` for Guix `librime`'s LuaJIT patterns) + `fcitx5-rime-ice` (`spread/packages/rime-ice.scm`, replacing `fcitx5-rime`'s `rime-data` input), and `fcitx5-textbridge`, `textbridge-server`, `textbridge-adb-connect` (`spread/packages/textbridge.scm`, pinned to `cc938cad`, keeping Python off user `PATH`).
  - Added `spread/fcitx5/home.scm` (`fcitx5`, `fcitx5-rime-ice`, `fcitx5-textbridge`, `fcitx5-gtk`/`gtk3`, `fcitx5-gtk4`, `fcitx5-qt`, Wayland IM env vars, disabled XDG autostart, repo-linked Rime custom YAML files, and compositor-bound `fcitx5` user Shepherd service) and `spread/textbridge/home.scm` (`textbridge-server` user Shepherd service with per-host `device_name`).
  - Japanese input method (`fcitx5-mozc` / `fcitx5-anthy`) is deferred; TextBridge Bluetooth packaging and service are deferred to Stage 5 bare-metal hosts with Bluetooth hardware.
- **4b (Media, documents, Neovim `image.nvim`, and remaining CLI tools, Done)**:
  - **4b-1 (Done)**: Added upstream Guix/Nonguix tools and apps (`aria2`, `fastfetch`, `ffmpeg`, `gdu` + `gdu.yaml`, `libreoffice`, `mpv` + `camera.sh`, `obs` + `obs-pipewire-audio-capture`, `obsidian`, `onefetch`, `pastel`, `qrencode`, `rsync`, `tealdeer`, `xeyes`, `xournalpp` + `LaserPointerShortcut`, `yt-dlp`, `zathura` + `zathura-pdf-mupdf` + themed `zathurarc`, `zip`), self-maintained packages (`bluetui 0.8.3`, `go-mtpfs 1.0.1` with `go-fuse/v2 2.11.0`, `scrcpy 5.2` with `sdl3` and desktop overrides, `bili23-downloader 2.22.1`), Zsh aliases (`shuffle`, `ca`, `onefetch`, `rsync`), MIME defaults, and Neovim `image.nvim` (`backend = "sixel"`, `processor = "magick_cli"`). `glow` and `obs-vaapi` are omitted by user request.
  - **4b-2 (Done)**: Packaged `rnote 0.14.2` (with `rnote-cli`, thin LTO without release debuginfo, untouched vendored Cargo crates, post-install Meson checks, and store-patched thumbnailer) and added `spread/rnote/home.scm` with `application/rnote` MIME default.
- **4c (Browsers, proxy, and proprietary / closed-source desktop apps, Done)**:
  - **4c-1 (Done)**: Added upstream Guix/Nonguix apps and system integrations: `ungoogled-chromium` (system `/etc/chromium/policies/{managed,recommended}` and `initial_preferences`, Wayland + `--password-store=basic` wrapper), `telegram-desktop`, `element-desktop`, `icedove` (Wayland wrapper + 4 declarative accounts in `~/.thunderbird/{profiles.ini,default/user.js}`), `bookmarks/seed.py` (isolated Python activation), `steam` (`STEAM_FORCE_CLIENT=steamrt64` wrapper + `steam-devices-udev-rules`), `zerotier` (`zerotier-service-type` + `zerotier-cli`), MIME defaults, and Guix `app_id` icons in `sworkstyle.toml`.
  - **4c-2 (Done)**: Packaged `clash-verge-rev 2.6.0` (`.deb` patched against Guix GTK3/WebKitGTK/libsoup3/`libappindicator`, XDG autostart, and `x-scheme-handler/clash`) and `nyxt 5.4.0` (extracted CEF AppImage launched via `bwrap` binding `/lib64/ld-linux-x86-64.so.2` to preserve the embedded SBCL core trailer, repo-linked `config.lisp` + `audio-indicator/`, generated theme `palette.json`, and default browser MIME handlers).
  - **4c-3 (Done)**: Packaged and integrated `wechat 4.1.13.29` (`.deb` patched against Guix + `libglvnd`, `bwrap` binding `/usr/bin/lsblk`, and `start_wechat.sh` `text-input-unstable-v3` desktop entry), `feishu 7.66.11` (`.deb` extracted via `dpkg-deb --fsys-tarfile`, Wayland IME desktop override, and URI scheme MIME handlers), `wemeet 3.26.10.401` (coroutine binary patch + `libwemeetwrap`/`wemeet-x11-fix`/`wemeet-camera-fix` `LD_PRELOAD` shims + `wemeet-xwayland` + `x-scheme-handler/wemeet`), and `waydroid 1.6.3` (`libglibutil`, `libgbinder`, `python-gbinder`, `nftables` networking, `/etc/gbinder.d/waydroid.conf`, D-Bus registration, `lxc`, on-demand `waydroid-container` Shepherd service, and Android MIME handlers; Nonguix `linux-lts` already enables `ANDROID_BINDER_IPC`/`ANDROID_BINDERFS`/`MEMFD_CREATE`/`PSI`).

### Stage 5: System parity, bare-metal hosts, and clean install dry run (Done)
- **5a (Common system parity and firewall, Done)**:
  - Added `spread/firewall/system.scm` (`nftables` default-deny inbound ruleset with idempotent `table inet filter` flush, link-local DHCPv6 client replies, `waydroid0` input and forward rules, SSH TCP 22, ZeroTier UDP 9993, WeChat private IPv4 TCP 8015, and TextBridge TCP 17321 / UDP 17322).
  - Added `spread/bluetooth/system.scm` (BlueZ with `Experimental`, `KernelExperimental`, `AutoEnable`, and `bluetoothctl`, enabled on bare-metal hosts) and packaged `textbridge-bluetooth-server` inside `textbridge-server` (38/38 unit tests passing, Python/GI runtime isolated off user `PATH`) with optional `textbridge-bluetooth-server` Shepherd service.
  - Added `udisks`, `upower`, `ntpd`, `smartd` (`-n -q never`, ordered after `user-processes`, `syslogd`, `udev`), `v4l2loopback` (`OBS Camera` on `/dev/video1`), `font-terminus` (`ter-u28n.psf.gz`) with the 16-color VT palette, common system utilities (`clinfo`, `efibootmgr`, `exfatprogs`, `file`, `lsof`, `net-tools`, `ntfs-3g`, `pciutils`, `psmisc`, `smartmontools`, `usbutils`, `wget`), aligned `no_proxy`/`NO_PROXY`, Sway-bound `clash-verge` autostart Shepherd service (disabled on VM), and per-host `sway/host.conf` hook.
- **5b (Bare-metal hosts `thinkbook` and `zephyrus-m16`, Done)**:
  - Packaged host-specific tools: `nvtop 4.1.0` (CMake with `libdrm` + `mesa`/`nvda` RUNPATH for `dlopen`), `lact 0.10.2` (official Debian 13 `.deb` + `spread/lact/system.scm` `lactd`, Polkit policy, and `/usr/share/hwdata/pci.ids`), `ryubing 1.4.0` (official Linux x64 release launched via `bwrap` to preserve the .NET single-file bundle), and `input-remapper 2.2.1` (pure Python with isolated `inputs`, patched store paths, and `spread/input-remapper/system.scm` D-Bus/Polkit/udev/Shepherd daemon).
  - Added `spreadconfig/hosts/thinkbook/{system.scm,sway/host.conf}` (`amdgpu` early KMS, `kvm-amd`, `rocm-opencl-runtime` + `/etc/OpenCL/vendors/amdocl64.icd`, `tlp` `0/1` conservation mode + `tlp-stat`, `lactd`, `bluetooth`, `elogind` power-key lock, `tuigreet` battery display, `btop` AMD GPU config, local proxy + `clash-verge` autostart).
  - Added `spreadconfig/hosts/zephyrus-m16/{system.scm,gaomon.scm,sway/host.conf}` (`kvm-intel`, `intel-media-driver/nonfree` + `libva-utils`, Nonguix `replace-mesa` on both OS and Home + `nvidia-service-type` with `nvda` + `nvidia-module-open` verified compiling against `linux-lts 6.18.68` + `nvidia-powerd`, `steam-nvidia`, `/data` mount with post-mount `zephyrus-data-dir` Shepherd service, `tlp` `0/80` + `USB_BLACKLIST=04e8:6860` + AC/BAT platform profile/EPP, China NTP servers, WirePlumber `51-zephyrus-m16-audio.conf`, `ZED_DEVICE_ID=46a6` scoped to `psst-pinentry` and `psst-polkit-agent`, GAOMON M5 V2 preset + boot/udev loader, `nvtop`, `ryubing`, `btop` `nvidia-driver` NVML wrapper + NVIDIA GPU config). `supergfxd` is skipped (systemd-coupled; NVIDIA dynamic PM + `prime-run` cover hybrid offload) and `asusd` is deferred until bare-metal testing.
- **5c (Clean from-scratch UEFI install dry run and cutover docs, Done)**:
  - Ran a cold-start UEFI installation via `scripts/guest-install.sh` from the Guix 1.5.0 Live ISO onto a blank 60G disk (using a local `guix publish` mirror), booted it via OVMF UEFI, and checked `linux-lts 6.18.68`, `v4l2loopback`, `nftables`, system services, Home profile activation, and `PATH` hygiene.

## Operational notes for resuming on another machine

- **Proxy**: `spreadconfig/hosts/vm/system.scm` defaults `%vm-proxy` to `http://10.0.2.2:7897` (QEMU SLIRP host proxy). Update or set to `#f` if the other machine does not expose a proxy on port `7897`.
- **Substitutes**: Primary fast mirror is `https://cache-cdn.guix.moe`. If `bordeaux.guix.gnu.org` is slow at peak hours, pass `--substitute-urls="https://cache-cdn.guix.moe https://ci.guix.gnu.org https://substitutes.nonguix.org"` to `sgs build` / `sgs reconfigure`. Avoid SJTU mirror (returns HTML redirects).
- **Channel bumps**: `spreadconfig/channels.scm` is pinned to a commit where Nonguix Cuirass has cached `linux-lts` substitutes. Always check Nonguix Cuirass and run `sgs dry-run` before bumping channels or adding large packages.
- **Snapshots**: Take `vm-snapshot create <tag>` while the VM is cleanly halted (`sudo /run/current-system/profile/sbin/halt`) before major stages.
