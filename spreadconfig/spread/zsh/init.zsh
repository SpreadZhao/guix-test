# Store-bound Zsh entrypoint (rendered via template-file).
# Keep Guix store plugin paths immutable here; daily interactive settings live
# in ~/.config/zsh/custom.zsh (repo-link, live-editable without reconfigure).

fpath=("@zsh_completions@" $fpath)

if [[ -r "${ZDOTDIR:-$HOME/.config/zsh}/custom.zsh" ]]; then
  source "${ZDOTDIR:-$HOME/.config/zsh}/custom.zsh"
fi

# Starship must follow the cursor-mode ZLE hooks in custom.zsh to track vi mode.
if command -v starship >/dev/null 2>&1; then
  eval "$(starship init zsh)"
fi

# fzf-tab reads completion styles from custom.zsh and FZF_DEFAULT_OPTS.
source "@zsh_fzf_tab@"

source "@zsh_autosuggestions@"

# Syntax highlighting must load last so it wraps all widgets.
source "@zsh_syntax_highlighting@"
