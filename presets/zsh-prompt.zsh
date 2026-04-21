# Zsh PROMPT segment for shakespeare.
# Reads ~/.claude/.shakespeare-active and prefixes the prompt with a badge.
#
# Install:
#   Append `source /path/to/presets/zsh-prompt.zsh` to your ~/.zshrc.

__shakespeare_badge() {
  local flag="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/.shakespeare-active"
  [[ -s "$flag" ]] || return 0
  local mode="${$(<$flag)//[[:space:]]/}"
  [[ -z "$mode" ]] && return 0
  print -n -- "%F{magenta}%B[BARD:${(U)mode}]%b%f "
}

setopt PROMPT_SUBST
if [[ -z "${__SHAKESPEARE_ORIG_PROMPT-}" ]]; then
  typeset -g __SHAKESPEARE_ORIG_PROMPT="$PROMPT"
  PROMPT='$(__shakespeare_badge)'"$__SHAKESPEARE_ORIG_PROMPT"
fi
