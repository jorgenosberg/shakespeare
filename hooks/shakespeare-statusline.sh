#!/usr/bin/env bash
# shakespeare — statusline badge.
#
# Reads $CLAUDE_CONFIG_DIR/.shakespeare-active and prints a badge.
# Designed to compose with an existing statusline: if
# $SHAKESPEARE_STATUSLINE_INNER is set, its stdout is appended after the badge.
# Reads Claude Code's statusline JSON payload from stdin (ignored here).

set -eu

cat > /dev/null || true  # drain stdin (JSON payload we don't need)

claude_dir="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
flag="$claude_dir/.shakespeare-active"

if [ ! -f "$flag" ]; then
  mode=""
else
  mode=$(head -c 32 "$flag" | tr -d '[:space:]')
fi

case "$mode" in
  lite|full|bard|sonnet|prose|commit|review)
    badge="[BARD:$(printf '%s' "$mode" | tr '[:lower:]' '[:upper:]')]"
    ;;
  *)
    badge=""
    ;;
esac

inner=""
if [ -n "${SHAKESPEARE_STATUSLINE_INNER_FILE:-}" ] && [ -x "$SHAKESPEARE_STATUSLINE_INNER_FILE" ]; then
  inner=$("$SHAKESPEARE_STATUSLINE_INNER_FILE" 2>/dev/null || true)
elif [ -n "${SHAKESPEARE_STATUSLINE_INNER:-}" ]; then
  inner=$(eval "$SHAKESPEARE_STATUSLINE_INNER" 2>/dev/null || true)
fi

if [ -n "$badge" ] && [ -n "$inner" ]; then
  printf '%s %s' "$badge" "$inner"
elif [ -n "$badge" ]; then
  printf '%s' "$badge"
elif [ -n "$inner" ]; then
  printf '%s' "$inner"
fi
