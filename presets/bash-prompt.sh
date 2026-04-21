# Bash PS1 prompt segment for shakespeare.
# Reads ~/.claude/.shakespeare-active and prefixes PS1 with [BARD:FULL]-style badge.
#
# Install:
#   Append `source /path/to/presets/bash-prompt.sh` to your ~/.bashrc.

__shakespeare_badge() {
  local flag="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/.shakespeare-active"
  [ -s "$flag" ] || return 0
  local mode
  mode=$(tr -d '[:space:]' < "$flag")
  [ -z "$mode" ] && return 0
  local upper
  upper=$(printf '%s' "$mode" | tr '[:lower:]' '[:upper:]')
  printf '\[\033[1;35m\][BARD:%s]\[\033[0m\] ' "$upper"
}

case ":${PROMPT_COMMAND:-}:" in
  *":__shakespeare_prompt_refresh:"*) ;;
  *) __shakespeare_prompt_refresh() { PS1="$(__shakespeare_badge)${__SHAKESPEARE_ORIG_PS1-$PS1}"; }
     : "${__SHAKESPEARE_ORIG_PS1:=$PS1}"
     PROMPT_COMMAND="__shakespeare_prompt_refresh${PROMPT_COMMAND:+;$PROMPT_COMMAND}"
     ;;
esac
