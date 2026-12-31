# guix-test migration handoff

Updated: 2027-01-01

## Current state

Stages 0 through 4 are complete and verified live inside the UEFI QEMU/KVM VM (booting via `greetd` + `tuigreet` into `sway`). See [PLAN.md](PLAN.md) for the stage breakdown and [README.md](README.md) for host VM bootstrap commands.

- Base system and shell: Nonguix `linux-lts`, ConnMan, `elogind`, `polkit`, `guix-home-service-type` (`sgs reconfigure` switches system and Home together), `zsh`, `starship`, `tmux` (`vim-tmux-navigator`, `tmux-fzf`, `prefix-highlight`, `scrollback.lua`, `tmux_attach.sh`, and on-demand `agent-notify`), `git` (`git-ai-commit`), `lazygit`, `fzf` (`fzf-popup`), `lf` (`trash-cli`, `lf.desktop`, `xdg-desktop-portal-termfilechooser`, `org-freedesktop-filemanager1-common`), `spread-preview-file`, `direnv` (`use_guix`), and pure-Lua Neovim (`lazy.nvim` + `nvim-treesitter` with on-demand `tree-sitter-cli`).
- Agents profile: Independent Guix profile at `$SPREADCONFIG_AGENTS_PROFILE` managed via `sgs agents build|dry-run|switch|generations|roll-back`. Wrappers expose `codex-{spreadzhao,supazodiac}`, `agy-{spreadzhao,supazodiac}` (starting per-profile `antigravity-remote-control-{spreadzhao,supazodiac}` user Shepherd services on demand once OAuth credentials exist), and bare `claude` without seeding `claude` config or putting raw `codex`/`agy` on `PATH`.
- Secrets, GPG, and Pass: `sops-guix` decrypts `spreadconfig/secrets/secrets.yaml` to `/run/secrets/` (`ramfs`, `0400`) using `/var/lib/spreadconfig/age/key.txt` (`root:root 0600`), managed via `sops-key init` and `sops-key edit`; `github-cli` links `gh/hosts.yml` to `/run/secrets/gh-hosts`, alongside `gnupg` and `password-store` (`pmenu`). `spreadconfig/secrets/` holds VM-only dummy fixtures (`shared-age-key.age` passphrase `1`).
- Wayland desktop and input method:
  - `sway`, `i3status-rust` (click-to-toggle clock via `custom` `cycle` for Guix `0.33.2`), `sworkstyle`, `xwayland-satellite`, `foot` (`foot-server`), `fuzzel`, `wl-clipboard` (`copy-file`), Noto-only + Symbols Nerd Font stack.
  - `fnott`, `notification-history` (isolated `python-dbus` `BecomeMonitor` listener writing SQLite), `swaylock`, `swayidle` (Shepherd `trigger-idle` SIGUSR1 action + `elogind` sleep/resume hooks), `sway_lock.sh`, `lock_policy.sh`, `darkman`, GTK 3/4 dark settings, Adwaita cursor, `dconf`, Qt portal env vars, `xdg-user-dirs`, per-module `home-mimeapps-service-type`, `loginctl` power entries, `change_audio.py`, `cliphist`, `grim`, `slurp`, `wayfreeze`, `swappy`, `swayimg`, `tesseract-ocr` (`chi_sim+eng`), `brightnessctl`, `shmooz`, and `org.neovim.nvim.desktop`.
  - `sni-watcher` + `tray.sh`/`tray.py` (isolated `python-dbus` menu), `pass-secret-service` + `pass-secret-portal`, `psst-auth` (`psst-polkit-agent` + `psst-pinentry` for GnuPG), and `mesa` for Vulkan ICD discovery.
  - `fcitx5` (`fcitx5-rime-ice` + `rime-ice`, `fcitx5-textbridge`, `fcitx5-gtk`/`gtk3`/`gtk4`, `fcitx5-qt`, Wayland IM env vars, disabled XDG autostart, Shepherd `fcitx5` under `sway-session`) and `textbridge-server` + `textbridge-adb-connect` (`textbridge-server` Shepherd service); Japanese IM is deferred.
- Media, documents, and CLI tools: `aria2`, `bili23-downloader`, `bluetui`, `fastfetch`, `ffmpeg`, `gdu`, `go-mtpfs`, `libreoffice`, `mpv` (`camera.sh`), `obs` (`obs-pipewire-audio-capture`), `obsidian`, `onefetch`, `pastel`, `qrencode`, `rnote` (`rnote-cli`), `rsync`, `scrcpy`, `tealdeer`, `xeyes`, `xournalpp` (`LaserPointerShortcut`), `yt-dlp`, `zathura` (`zathura-pdf-mupdf`, themed `zathurarc`), `zip`, Neovim `image.nvim` (`sixel` + `magick_cli`), and MIME defaults (`glow` and `obs-vaapi` omitted by user request).
- Browsers, proxy, communication, gaming, VPN, and virtualization: `ungoogled-chromium` (system `/etc/chromium/` policies + Wayland/`--password-store=basic` wrapper), `nyxt` (CEF AppImage via `bwrap`, repo-linked `config.lisp` + `audio-indicator/`, generated theme `palette.json`, default browser MIME handlers), `clash-verge-rev` (GTK3/WebKitGTK/`libappindicator` tray, XDG autostart, `x-scheme-handler/clash`), `telegram-desktop`, `element-desktop`, `icedove` (Wayland wrapper + 4 declarative accounts in `~/.thunderbird/`), `bookmarks/seed.py` (isolated Python activation), `steam` (`STEAM_FORCE_CLIENT=steamrt64` wrapper + `steam-devices-udev-rules`), `zerotier` (`zerotier-service-type` + `zerotier-cli`), `wechat` (`bwrap` `/usr/bin/lsblk` bind + `start_wechat.sh` `text-input-unstable-v3`), `feishu` (Wayland IME desktop override + URI schemes), `wemeet` (coroutine patch + `LD_PRELOAD` Wayland/audio/camera shims + `wemeet-xwayland`), and `waydroid` (`libglibutil`, `libgbinder`, `python-gbinder`, `lxc`, `/etc/gbinder.d/waydroid.conf`, D-Bus registration, on-demand `waydroid-container` Shepherd service, and APK/market MIME handlers).

## Active constraints and user decisions

- No Nix switch on the host: follow `/home/spreadzhao/workspaces/spreadconfig/GEMINI.md`, and run `sgs reconfigure` only inside the disposable Guix VM.
- Match current NixOS `spreadconfig` strictly: before implementing each stage, audit `/home/spreadzhao/workspaces/spreadconfig` and Guix package availability; do not invent tools absent from NixOS, and ask before introducing Guix-only substitutions.
- Fonts: package only Noto fonts (`font-google-noto*`) and `font-nerd-symbols`. Rewrite any upstream app config referencing other fonts (e.g., `SourceCodePro`, `Unifont`) to Noto equivalents.
- Zero global compilers, LSPs, or Python on user `PATH`: keep compilers and LSPs in per-project Guix `manifest.scm` devShells. Scope Python helpers (`agent-notify`, `change_audio.py`, `notification-history-listener`, `sway-tray`) and `pass-secret-service` to store references or isolated Guix profiles so `python3`, `pypass`, and `pass_secret_service` stay off user `PATH`.
- Approved Stage 3 substitutions and parity decisions:
  - `swappy` instead of `satty` (upstream Guix package, avoids building GTK4 + Rust crates).
  - `trash-cli` (`trash-put`) for `lf`, matching NixOS (no `gio`).
  - `python-dbus` (`BecomeMonitor` / D-Bus calls) instead of systemd's `busctl` in `notification-history` and `tray.py`.
  - `loginctl` instead of `systemctl` for power desktop entries.
  - `xdg-desktop-portal-gtk` omitted (matching NixOS `xdg.nix`; only `wlr`, `darkman`, `termfilechooser`, and `pass-secret-portal` are configured).

## Guix-specific constraints and patterns to preserve

- User Shepherd graphical services:
  - Wrap `make-forkexec-constructor` in `(lambda _ ((make-forkexec-constructor ... #:environment-variables (environ))))` so services inherit the `WAYLAND_DISPLAY`/`DISPLAY`/`SWAYSOCK` exported by `sway-session` at start time.
  - Set `(auto-start? #f)` and `(respawn? #f)` on all compositor-bound services (`requirement` includes `sway-session`) so compositor shutdown does not trigger respawn races. Because Shepherd disables `(respawn? #f)` services after any non-zero exit, `spreadconfig/spread/sway/scripts/sway-session.sh` runs `herd enable` before `herd start`.
  - Shepherd 1.0 replaces `system*` with `spawn-command` using boot-time `(default-environment-variables)`. Pass `-s` with `(getenv "SWAYSOCK")` explicitly (as `swayidle`'s stop handler does) when calling `swaymsg` inside a Shepherd handler.
  - Reference `shepherd-1.0` (not legacy `shepherd`) whenever invoking `herd` by store path.
- `greetd` + `elogind` PAM: keep `greetd-strip-pam-mount` positioned after `(service greetd-service-type ...)` in `spreadconfig/spread/greetd/system.scm` so `elogind` alone mounts `/run/user/<uid>`.
- `libelogind` ABI compatibility: Guix `elogind` exports `libelogind.pc` (`sd_bus_*`, `sd_event_*`) and `libelogind.so.0` with `LIBSYSTEMD_209`/`LIBSYSTEMD_213` symbol versions. C tools (`org-freedesktop-filemanager1-common`, `sni-watcher`, `pass-secret-portal`) compile directly against `libelogind`; prebuilt binaries needing `sd_pid_get_*`/`sd_uid_get_display` (`psst-polkit-agent`) work via `patchelf --replace-needed libsystemd.so.0 libelogind.so.0`.
- Vulkan ICD discovery: `mesa` is in `spreadconfig/spread/desktop/home.scm` so `~/.guix-home/profile/share/vulkan/icd.d` appears on `$XDG_DATA_DIRS` for `vulkan-loader` (required by GPUI in `psst`).
- Guix environment serialization: `home-environment-variables-service-type` double-quotes values and escapes backslashes in `setup-environment`. Avoid embedding literal `$VAR` expressions meant for runtime subprocess expansion (for example, `spread-preview-file` reads `FZF_PREVIEW_COLUMNS`/`FZF_PREVIEW_LINES` directly instead of passing them through `FZF_CTRL_T_OPTS`). Guard sourcing of Guix `etc/profile` or `setup-environment` with `set +u` / `set -u`.
- Session startup hot reload: `sway-session.sh` invokes `org.freedesktop.DBus.ReloadConfig` so newly added `.service` files become activatable after in-session `sgs reconfigure`, and calls `gpg-connect-agent updatestartuptty /bye` before starting `pass-secret-service`.
- Fast substitutes: pass `--substitute-urls="https://cache-cdn.guix.moe https://substitutes.nonguix.org https://ci.guix.gnu.org"` to `sgs` / `guix` commands inside the VM if `bordeaux.guix.gnu.org` is slow.

## Next steps

1. Stage 5 (Bare-metal dry run and `thinkbook` cutover):
   - Run a clean UEFI install in a blank test VM to verify reproducibility.
   - Add `spreadconfig/hosts/thinkbook/system.scm` (default `linux-firmware`, AMD iGPU + LACT, ConnMan Wi-Fi, Bluetooth + `textbridge-bluetooth-server`, backlight, suspend/resume, per-host `sway/host.conf`, dual-boot ESP, XDG autostart runner or Shepherd service for `clash-verge`, optional WeChat LAN TCP 8015 and `waydroid0` nftables rules, and remaining system utilities) and replace VM dummy fixtures in `spreadconfig/secrets/` with real secrets.

## Verification reminders

- After editing shell scripts, run `bash -n`/`sh -n`, `shellcheck`, `shfmt -d -i 2 -ci`, and `git diff --check`; run `guild compile -W2` on modified `.scm` files and `python3 -B` syntax checks on `.py` files (never leave `__pycache__` in `spreadconfig/`).
- Validate in the VM with `sgs dry-run`, then `sgs reconfigure`, and verify live services under the running Sway session (`herd status`, Shepherd logs in `~/.local/state/shepherd/`).
- For screenshots of the VM display (`virtio-vga-gl` + `sdl,gl=on`), run `grim` inside the guest rather than QMP `screendump` or host `grim`.
