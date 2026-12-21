# PATH
export PATH="$HOME/.local/bin:$PATH"
export PATH="$HOME/.bun/bin:$PATH"
export PATH="$HOME/.local/opt/go/bin:$PATH"
export PATH="$HOME/Library/pnpm:$PATH"
export PATH="/opt/homebrew/opt/rustup/bin:$PATH"

# Environment
export EDITOR=nvim
export STARSHIP_CONFIG="$HOME/.config/starship.toml"
export GIT_CONFIG_GLOBAL="$HOME/.config/git/config"
export BUN_INSTALL="$HOME/.bun"
export PNPM_HOME="$HOME/Library/pnpm"
export LOCALHOST_KEY="$HOME/.certs/localhost-key.pem"
export LOCALHOST_CERT="$HOME/.certs/localhost.pem"

# fnm
FNM_PATH="/Users/santidalmasso/Library/Application Support/fnm"
if [ -d "$FNM_PATH" ]; then
  export PATH="/Users/santidalmasso/Library/Application Support/fnm:$PATH"
  eval "`fnm env`"
fi

# Tools
eval "$(starship init zsh)"
eval "$(zoxide init zsh)"
eval "$(atuin init zsh)"
eval "$(fnm env --use-on-cd --shell zsh)"

# Plugins
source "$(brew --prefix)/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"
[ -s "$HOME/.config/envman/load.sh" ] && source "$HOME/.config/envman/load.sh"
[ -s "$HOME/.local/bin/env" ] && source "$HOME/.local/bin/env"

# Key bindings
bindkey '^w' autosuggest-execute
bindkey '^e' autosuggest-accept
bindkey '^u' autosuggest-toggle
bindkey '^L' vi-forward-word
bindkey '^k' up-line-or-search
bindkey '^j' down-line-or-search

# Navigation
alias ..="cd .."
alias ...="cd ../.."
alias ....="cd ../../.."
alias .....="cd ../../../.."

# Eza
alias ls="eza"
alias ll="eza -l"
alias la="eza -la"
alias l="eza -l --icons --git -a"
alias lt="eza --tree --level=2 --long --icons --git"
alias ltree="eza --tree --level=2 --icons --git"

# Aliases
alias search="fzf --preview 'bat --color=always --style=numbers --line-range=:500 {}' | xargs nvim"
alias python="python3"
export GIT_CONFIG_GLOBAL=~/.config/git/config

export LOCALHOST_KEY="$HOME/.certs/localhost-key.pem"
export LOCALHOST_CERT="$HOME/.certs/localhost.pem"

# Completions
autoload -Uz compinit && compinit -C

if [ -f '/Users/santidalmasso/Downloads/google-cloud-sdk/path.zsh.inc' ]; then . '/Users/santidalmasso/Downloads/google-cloud-sdk/path.zsh.inc'; fi

if [ -f '/Users/santidalmasso/Downloads/google-cloud-sdk/completion.zsh.inc' ]; then . '/Users/santidalmasso/Downloads/google-cloud-sdk/completion.zsh.inc'; fi

# Worktrees
WT_SCRIPTS="$HOME/.agents/skills/worktrees/scripts"

_wt_root() {
  local common
  common=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || { echo "not inside a git repository" >&2; return 1; }
  [[ ${common:t} == .bare ]] || { echo "$common is not a .bare repository" >&2; return 1; }
  print -r -- ${common:h}
}

_wt_open() {
  local dir
  dir=$("$@") || return
  cd "$dir" && "$WT_SCRIPTS/setup-worktree.sh" "$dir"
}

wt() {
  [[ -n $1 ]] || { echo "usage: wt <branch> [base]" >&2; return 2; }
  _wt_open "$WT_SCRIPTS/new-worktree.sh" "${1//\//-}" "$1" ${2:+"$2"}
}

wtd() {
  [[ -n $1 ]] || { echo "usage: wtd <branch> [name]" >&2; return 2; }
  _wt_open "$WT_SCRIPTS/review-worktree.sh" "$@"
}

wtr() {
  local keep=()
  [[ $1 == -k || $1 == --keep-branch ]] && { keep=(--keep-branch); shift; }
  local root name
  root=$(_wt_root) || return
  if [[ -n $1 ]]; then
    name=${1%/}
  else
    name=$(git rev-parse --show-toplevel 2>/dev/null) && name=${name:t} || { echo "usage: wtr [-k] <name>" >&2; return 2; }
  fi
  if [[ ${PWD:A} == $root/$name || ${PWD:A} == $root/$name/* ]]; then
    local default
    default=$(git -C "$root" symbolic-ref --quiet --short refs/remotes/origin/HEAD) || return
    cd "$root/${default#origin/}" || return
  fi
  "$WT_SCRIPTS/remove-worktree.sh" "${keep[@]}" "$name"
}

wtcd() {
  local root
  root=$(_wt_root) || return
  cd "$root/${1:-}"
}

wtl() { git worktree list; }
wtp() { git worktree prune -v; }

_wt_names() {
  local root
  root=$(_wt_root 2>/dev/null) || return
  local paths=(${(f)"$(git -C "$root" worktree list --porcelain | sed -n 's/^worktree //p')"})
  compadd -- ${${paths:t}:#.bare}
}
compdef _wt_names wtcd wtr
