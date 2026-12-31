# Interactive Zsh settings (repo-link -> live-editable without reconfigure).

bindkey -v
KEYTIMEOUT=1

# History
mkdir -p "${XDG_STATE_HOME:-$HOME/.local/state}/zsh"
HISTFILE="${XDG_STATE_HOME:-$HOME/.local/state}/zsh/history"
HISTSIZE=50000
SAVEHIST=50000
setopt APPEND_HISTORY
setopt EXTENDED_HISTORY
setopt HIST_FIND_NO_DUPS

# Completion
mkdir -p "${XDG_CACHE_HOME:-$HOME/.cache}/zsh"
zmodload zsh/complist
autoload -Uz compinit
compinit -d "${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompdump"

zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path "${XDG_CACHE_HOME:-$HOME/.cache}/zsh/.zcompcache"
zstyle ':completion:*' complete true
zstyle ':completion:*' complete-options true
zstyle ':completion:*' file-sort modification
zstyle ':completion:*:*:cd:*' tag-order local-directories directory-stack path-directories
zstyle ':completion:*' group-name ''
zstyle ':completion:*:*:-command-:*:*' group-order aliases builtins functions commands
zstyle ':completion:*' matcher-list '' 'm:{a-zA-Z}={A-Za-z}' 'r:|[._-]=* r:|=*' 'l:|=* r:|=*'
zstyle ':completion:*' keep-prefix true
zstyle -e ':completion:*:(ssh|scp|sftp|rsh|rsync):hosts' hosts \
  'reply=(${=${${(f)"$(cat {/etc/ssh_,~/.ssh/known_}hosts(|2)(N) /dev/null)"}%%[# ]*}//,/ })'
zstyle ':completion:*:git-checkout:*' sort false
zstyle ':completion:*:descriptions' format '[%d]'
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*' menu no
zstyle ':completion:*' completer _extensions _complete _approximate

zstyle ':fzf-tab:complete:*:*' fzf-preview '[ -e "$realpath" ] && spread-preview-file "$realpath" "${FZF_PREVIEW_COLUMNS:-80}" "${FZF_PREVIEW_LINES:-24}"'
zstyle ':fzf-tab:*' use-fzf-default-opts yes
zstyle ':fzf-tab:*' switch-group '<' '>'

zle -C alias-expansion complete-word _generic
bindkey '^Xa' alias-expansion
zstyle ':completion:alias-expansion:*' completer _expand_alias

# Vi-mode cursor shapes (block in normal mode, beam in insert mode)
_spread_cursor_mode() {
  local cursor_block='\e[2 q'
  local cursor_beam='\e[6 q'

  zle-keymap-select() {
    if [[ ${KEYMAP} == vicmd ]] || [[ $1 = 'block' ]]; then
      echo -ne $cursor_block
    elif [[ ${KEYMAP} == main ]] || [[ ${KEYMAP} == viins ]] || [[ ${KEYMAP} = '' ]] || [[ $1 = 'beam' ]]; then
      echo -ne $cursor_beam
    fi
  }

  zle-line-init() {
    echo -ne $cursor_beam
  }

  zle -N zle-keymap-select
  zle -N zle-line-init
}

# Vi text-objects & surround
_spread_prompt_widgets() {
  autoload -Uz edit-command-line
  zle -N edit-command-line
  bindkey -M vicmd ^E edit-command-line

  autoload -Uz surround
  zle -N delete-surround surround
  zle -N add-surround surround
  zle -N change-surround surround
  bindkey -M vicmd cs change-surround
  bindkey -M vicmd ds delete-surround
  bindkey -M vicmd ys add-surround
  bindkey -M visual S add-surround

  autoload -Uz select-bracketed select-quoted
  zle -N select-quoted
  zle -N select-bracketed
  local km c
  for km in viopp visual; do
    bindkey -M $km -- '-' vi-up-line-or-history
    for c in {a,i}${(s..)^:-\'\"\`\|,./:;=+@}; do
      bindkey -M $km $c select-quoted
    done
    for c in {a,i}${(s..)^:-'()[]{}<>bB'}; do
      bindkey -M $km $c select-bracketed
    done
  done
}

# OSC 7 pwd reporting and command window title for foot/sworkstyle
_spread_term_hooks() {
  autoload -Uz add-zsh-hook
  osc7-pwd() {
    emulate -L zsh
    setopt extendedglob
    local LC_ALL=C
    printf '\e]7;file://%s%s\e\\' $HOST ${PWD//(#m)([^@-Za-z&-;_~])/%${(l:2::0:)$(([##16]#MATCH))}}
  }
  chpwd-osc7-pwd() {
    (( ZSH_SUBSHELL )) || osc7-pwd
  }
  preexec-foot-title() {
    printf '\e]0;%s(foot)\e\\' "${(q)1}"
  }
  add-zsh-hook -Uz chpwd chpwd-osc7-pwd
  add-zsh-hook -Uz preexec preexec-foot-title
}

_spread_cursor_mode
_spread_prompt_widgets
_spread_term_hooks
unset -f _spread_cursor_mode _spread_prompt_widgets _spread_term_hooks

# Interactive tool integrations
if command -v fzf >/dev/null 2>&1; then
  eval "$(fzf --zsh)"

  # Add preview only for bare interactive runs; keep piped/optioned calls untouched.
  fzf() {
    if [[ -t 0 && $# -eq 0 ]]; then
      command fzf --preview 'spread-preview-file {} "${FZF_PREVIEW_COLUMNS:-80}" "${FZF_PREVIEW_LINES:-24}"'
    else
      command fzf "$@"
    fi
  }

  _fzf_comprun() {
    local command=$1
    shift
    case "$command" in
      export | unset) command fzf --preview 'printenv -- {}' "$@" ;;
      ssh)            command fzf --preview 'ssh -G {}' "$@" ;;
      *)              command fzf --preview 'spread-preview-file {} "${FZF_PREVIEW_COLUMNS:-80}" "${FZF_PREVIEW_LINES:-24}"' "$@" ;;
    esac
  }
fi

if command -v zoxide >/dev/null 2>&1; then
  eval "$(zoxide init zsh)"
fi

if command -v direnv >/dev/null 2>&1; then
  eval "$(direnv hook zsh)"
fi

lfcd() {
  local start_dir last_dir
  start_dir=${PWD//\\/\\\\}
  start_dir=${start_dir//\"/\\\"}
  last_dir=$(command lf -print-last-dir -command "map q :cd \"$start_dir\"; quit" "$@") || return
  if [[ -n $last_dir && $last_dir != "$PWD" ]]; then
    builtin cd -- "$last_dir"
  fi
}

vi-yank-wlclip() {
  zle vi-yank
  if [[ -n ${WAYLAND_DISPLAY:-} ]] && command -v wl-copy >/dev/null 2>&1; then
    print -rn -- "$CUTBUFFER" | wl-copy --type 'text/plain;charset=utf-8'
  fi
}
zle -N vi-yank-wlclip
bindkey -M vicmd 'y' vi-yank-wlclip

# Aliases & pager
alias grep='grep --color=auto'
alias cat='bat'
alias df='duf'
alias du='dust'
alias cd='z'
alias ls='eza --icons'
alias ll='eza -l --git --icons'
alias la='eza -la --git --icons'
alias l='eza -lah --git --icons'
alias lg='lazygit'
alias lf='lfcd'
alias vi='nvim'
alias vim='nvim'
alias n='nvim .'
alias ff='start_floating_foot.sh'
alias se='sudoedit'
alias rm='rm -Iv'
alias mv='mv -iv'
alias cp='cp -iv'
alias mkdir='mkdir -v'
alias c='clear'
alias q='exit'
alias wk='cd "$HOME/workspaces"'
alias sf='cd "$HOME/workspaces/spreadconfig"'
alias shuffle='mpv --shuffle --force-window --autofit-smaller=800x500 .'
alias ca='$HOME/workspaces/spreadconfig/spread/mpv/camera.sh'
alias onefetch='onefetch -T programming markup prose data'
alias rsync='rsync --progress'
alias -g -- --help='--help 2>&1 | bat --language=help --style=plain'

export LESS='-R --use-color -Dd+r$Du+b$'
export MANPAGER="sh -c 'awk '\''{ gsub(/\x1B\[[0-9;]*m/, \"\", \$0); gsub(/.\x08/, \"\", \$0); print }'\'' | bat -p -lman'"
