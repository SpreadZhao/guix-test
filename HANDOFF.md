# guix-test migration handoff

Updated: 2027-01-01

## Current state

Stages 0 through 5 are complete. The desktop and system stack is verified live in the UEFI QEMU/KVM VM (System Generation 45) and reproduced from scratch via a fresh UEFI Live ISO install onto a blank disk image. Both bare-metal host configurations (`thinkbook` and `zephyrus-m16`) compile, pass `guix system build --dry-run`, and pass Shepherd dependency-graph checks; `zephyrus-m16`'s `nvidia-module-open` module builds against `linux-lts 6.18.68`. See [PLAN.md](PLAN.md) for the stage breakdown and [README.md](README.md) for VM and bare-metal cutover steps.

- Base system, hardware, and firewall: Nonguix `linux-lts` (`6.18.68`), `v4l2loopback` (`OBS Camera` on `/dev/video1`), ConnMan, `elogind`, `polkit`, `udisks`, `upower`, `ntpd`, `smartd`, `nftables` default-deny inbound firewall (loopback, ICMP/ICMPv6, link-local DHCPv6, `waydroid0`, SSH, ZeroTier, WeChat LAN, TextBridge), `font-terminus` + 16-color VT palette, system diagnostic and filesystem utilities, `guix-home-service-type` (`sgs reconfigure` switches system and Home together), and bare-metal BlueZ.
- Shell, CLI, and Neovim: `zsh`, `starship`, `tmux` (`vim-tmux-navigator`, `tmux-fzf`, `prefix-highlight`, `scrollback.lua`, `tmux_attach.sh`, on-demand `agent-notify`), `git` (`git-ai-commit`), `lazygit`, `fzf` (`fzf-popup`), `lf` (`trash-cli`, `lf.desktop`, `xdg-desktop-portal-termfilechooser`, `org-freedesktop-filemanager1-common`), `spread-preview-file`, `direnv` (`use_guix`), and pure-Lua Neovim (`lazy.nvim` + `nvim-treesitter` with on-demand `tree-sitter-cli`).
- Agents profile: Independent Guix profile at `$SPREADCONFIG_AGENTS_PROFILE` managed via `sgs agents build|dry-run|switch|generations|roll-back`. Wrappers expose `codex-{spreadzhao,supazodiac}`, `agy-{spreadzhao,supazodiac}` (starting per-profile `antigravity-remote-control-{spreadzhao,supazodiac}` user Shepherd services on demand once OAuth credentials exist), and bare `claude` without seeding `claude` config or putting raw `codex`/`agy` on `PATH`.
- Secrets, GPG, and Pass: `sops-guix` decrypts `spreadconfig/secrets/secrets.yaml` to `/run/secrets/` (`ramfs`, `0400`) using `/var/lib/spreadconfig/age/key.txt` (`root:root 0600`), managed via `sops-key init` and `sops-key edit`; `github-cli` links `gh/hosts.yml` to `/run/secrets/gh-hosts`, alongside `gnupg` and `password-store` (`pmenu`). `spreadconfig/secrets/` holds VM-only dummy fixtures (`shared-age-key.age` passphrase `1`).
- Wayland desktop and input method:
  - `sway`, `i3status-rust` (click-to-toggle clock via `custom` `cycle` for Guix `0.33.2`), `sworkstyle`, `xwayland-satellite`, `foot` (`foot-server`), `fuzzel`, `wl-clipboard` (`copy-file`), Noto-only + Symbols Nerd Font stack.
  - `fnott`, `notification-history` (isolated `python-dbus` `BecomeMonitor` listener writing SQLite), `swaylock`, `swayidle` (Shepherd `trigger-idle` SIGUSR1 action + `elogind` sleep/resume hooks), `sway_lock.sh`, `lock_policy.sh`, `darkman`, GTK 3/4 dark settings, Adwaita cursor, `dconf`, Qt portal env vars, `xdg-user-dirs`, per-module `home-mimeapps-service-type`, `loginctl` power entries, `change_audio.py`, `cliphist`, `grim`, `slurp`, `wayfreeze`, `swappy`, `swayimg`, `tesseract-ocr` (`chi_sim+eng`), `brightnessctl`, `shmooz`, and `org.neovim.nvim.desktop`.
  - `sni-watcher` + `tray.sh`/`tray.py` (isolated `python-dbus` menu), `pass-secret-service` + `pass-secret-portal`, `psst-auth` (`psst-polkit-agent` + `psst-pinentry` for GnuPG), and `mesa` for Vulkan ICD discovery.
  - `fcitx5` (`fcitx5-rime-ice` + `rime-ice`, `fcitx5-textbridge`, `fcitx5-gtk`/`gtk3`/`gtk4`, `fcitx5-qt`, Wayland IM env vars, disabled XDG autostart, Shepherd `fcitx5` under `sway-session`) and `textbridge-server` (both Wi-Fi HTTP and Bluetooth RFCOMM daemons) + `textbridge-adb-connect`; Japanese IM is deferred.
- Media, documents, browsers, proxy, communication, gaming, and virtualization:
  - `aria2`, `bili23-downloader`, `bluetui`, `fastfetch`, `ffmpeg`, `gdu`, `go-mtpfs`, `libreoffice`, `mpv`, `obs` (`obs-pipewire-audio-capture`), `obsidian`, `onefetch`, `pastel`, `qrencode`, `rnote`, `rsync`, `scrcpy`, `tealdeer`, `xeyes`, `xournalpp`, `yt-dlp`, `zathura`, `zip`, Neovim `image.nvim` (`glow` and `obs-vaapi` omitted by user request).
  - `ungoogled-chromium`, `nyxt` (CEF AppImage via `bwrap`), `clash-verge-rev` (Sway Shepherd autostart on bare metal, disabled on VM), `telegram-desktop`, `element-desktop`, `icedove` (4 declarative accounts in `~/.thunderbird/`), `bookmarks/seed.py`, `steam` (`steam-nvidia` on `zephyrus-m16`), `zerotier`, `wechat`, `feishu`, `wemeet`, and `waydroid`.
- Bare-metal host configs:
  - `spreadconfig/hosts/thinkbook/{system.scm,sway/host.conf}`: AMD `amdgpu` early KMS + `kvm-amd`, `rocm-opencl-runtime` OpenCL ICD, `lact` (`lactd` + `/usr/share/hwdata/pci.ids`), `tlp` battery conservation mode, `bluetooth` + `textbridge-bluetooth-server`, `elogind` power-key lock, `tuigreet` battery display, `btop` AMD GPU config, `clash-verge` autostart + local proxy.
  - `spreadconfig/hosts/zephyrus-m16/{system.scm,gaomon.scm,sway/host.conf}`: Intel `kvm-intel`, `intel-media-driver/nonfree` + `libva-utils`, Nonguix `replace-mesa` on both `operating-system` and `home-environment` + `nvidia-service-type` (`nvda`, `nvidia-module-open`, `nvidia-powerd`), `steam-nvidia`, `/data` mount (`mount-may-fail? #t`) + post-mount `zephyrus-data-dir` Shepherd service, `tlp` charge threshold and AC/BAT profiles, China NTP servers, WirePlumber audio profile rule, `ZED_DEVICE_ID` scoped to `psst-pinentry` and `psst-polkit-agent`, `input-remapper` + GAOMON M5 V2 preset and loader, `nvtop`, `ryubing`, `btop` `nvidia-driver` NVML wrapper + GPU config.

## Active constraints and user decisions

- No Nix switch on the host: follow `/home/spreadzhao/workspaces/spreadconfig/GEMINI.md`, and run `sgs reconfigure` only inside the disposable Guix VM or on an installed Guix host.
- Match current NixOS `spreadconfig` strictly: do not invent tools absent from NixOS, and ask before introducing Guix-only substitutions.
- Fonts: package only Noto fonts (`font-google-noto*`) and `font-nerd-symbols` (plus `font-terminus` solely for the Linux VT console).
- Zero global compilers, LSPs, or Python on user `PATH`: keep compilers and LSPs in per-project Guix `manifest.scm` devShells, and keep Python runtime helpers (`agent-notify`, `change_audio.py`, `notification-history-listener`, `sway-tray`, `pass-secret-service`, `textbridge-server`, `waydroid`, `input-remapper`) isolated in `inputs` or private profiles so `python3` stays off user `PATH`.
- Approved substitutions and deferrals:
  - `swappy` instead of `satty`; `trash-cli` (`trash-put`) for `lf`; `python-dbus` instead of `busctl`; `loginctl` instead of `systemctl`; `xdg-desktop-portal-gtk` omitted; `glow`, `obs-vaapi`, and Japanese IM omitted/deferred.
  - `supergfxd` skipped on `zephyrus-m16` (upstream hard-calls `systemctl` and mutates `/etc/modprobe.d` at runtime; NVIDIA dynamic PM + `prime-run` handle hybrid offload and D3cold sleep directly).
  - `asusd` deferred on `zephyrus-m16` until bare-metal testing (TLP handles the 0/80 charge threshold and AC/BAT platform profile/EPP switching).

## Guix-specific constraints and patterns to preserve

- User Shepherd graphical services:
  - Wrap `make-forkexec-constructor` in `(lambda _ ((make-forkexec-constructor ... #:environment-variables (environ))))` so services inherit `WAYLAND_DISPLAY`/`DISPLAY`/`SWAYSOCK` exported by `sway-session`.
  - Set `(auto-start? #f)` and `(respawn? #f)` on compositor-bound services (`requirement` includes `sway-session`); `sway-session.sh` runs `herd enable` before `herd start`.
  - Pass `-s` with `(getenv "SWAYSOCK")` explicitly when calling `swaymsg` inside a Shepherd handler, and reference `shepherd-1.0` whenever invoking `herd` by store path.
- `greetd` + `elogind` PAM: keep `greetd-strip-pam-mount` after `(service greetd-service-type ...)` in `spreadconfig/spread/greetd/system.scm` so `elogind` alone mounts `/run/user/<uid>`.
- `replace-mesa` scope on `zephyrus-m16`: Guix's `home-environment-compiler` applies `(home-environment-transformation he)` independently of `(operating-system-transformation os)`. Always wrap both `(operating-system ...)` and `(make-home ...)` with `replace-mesa`, and reference `(this-package-input "mesa")` inside custom packages (`nvtop`, `lact`, `ryubing`) so direct grafts rewrite them too.
- `libelogind` ABI compatibility: C tools compile against `libelogind`; prebuilt binaries needing `sd_pid_get_*`/`sd_uid_get_display` (`psst-polkit-agent`) use `patchelf --replace-needed libsystemd.so.0 libelogind.so.0`.
- Appended binary payloads: keep `nyxt` (SBCL core trailer) and `ryubing` (.NET single-file bundle) ELF binaries untouched (no `patchelf`, no `strip`) and bind `/lib64/ld-linux-x86-64.so.2` via `bwrap`.
- Non-boot mounts: never create subdirectories under `needed-for-boot? #f` mounts (such as `/data/spreadzhao`) from `activation-service-type`; use a one-shot Shepherd service requiring `(file-system-<mount>)` and checking that `stat:dev` differs from `/`.
- Fast substitutes: pass `--substitute-urls="https://cache-cdn.guix.moe https://substitutes.nonguix.org https://ci.guix.gnu.org"` to `sgs` / `guix` commands if `bordeaux.guix.gnu.org` is slow.

## Next steps (bare-metal cutover)

1. Replace VM-only `spreadconfig/secrets/` and `.sops.yaml` fixtures with real secrets and age key.
2. Verify partition UUIDs with `lsblk -f` before running `guix system init` on `thinkbook` or `zephyrus-m16`.
3. Follow the bare-metal cutover procedure in [README.md](README.md) (`passwd`, `sgs pull`, `sops-key init`, `sgs agents switch`, Neovim `Lazy! restore` + `treesitter.sync()`).
4. After live testing on `zephyrus-m16`, decide whether `asusd` (keyboard Aura lighting) is still wanted.

## Verification reminders

- After editing shell scripts, run `bash -n`/`sh -n`, `shellcheck`, `shfmt -d -i 2 -ci`, and `git diff --check`; run `guild compile -W2` on modified `.scm` files and `python3 -B` syntax checks on `.py` files (never leave `__pycache__` in `spreadconfig/`).
- Validate changes against all three hosts (`SPREADCONFIG_HOST={vm,thinkbook,zephyrus-m16} sgs dry-run`) and live inside the VM (`sgs reconfigure`, `herd status`, `PATH` hygiene).
- For screenshots of the VM display (`virtio-vga-gl` + `sdl,gl=on`), run `grim` inside the guest rather than QMP `screendump` or host `grim`.
