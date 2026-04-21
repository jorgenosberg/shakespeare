# Powerlevel10k segment for shakespeare.
# Reads ~/.claude/.shakespeare-active and renders a [BARD:FULL]-style segment.
#
# Install:
#   1. Append this file to your ~/.p10k.zsh (or source it from there).
#   2. Add `shakespeare` to either POWERLEVEL9K_LEFT_PROMPT_ELEMENTS or
#      POWERLEVEL9K_RIGHT_PROMPT_ELEMENTS in your ~/.p10k.zsh.

function prompt_shakespeare() {
  local flag="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/.shakespeare-active"
  [[ -s "$flag" ]] || return
  local mode="${$(<$flag)//[[:space:]]/}"
  [[ -n "$mode" ]] || return
  p10k segment -f magenta -i '📜' -t "BARD:${(U)mode}"
}

function instant_prompt_shakespeare() { prompt_shakespeare; }

typeset -g POWERLEVEL9K_SHAKESPEARE_FOREGROUND=magenta
