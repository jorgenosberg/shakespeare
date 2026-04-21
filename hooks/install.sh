#!/usr/bin/env bash
# shakespeare — standalone hook installer (bash).
#
# Merges SessionStart + UserPromptSubmit hooks into $CLAUDE_CONFIG_DIR/settings.json
# so the plugin works without the Claude Code plugin marketplace. Uses node to
# read/write JSON (node is already required for the hooks themselves).
#
# Usage:
#   bash hooks/install.sh            # install, using this repo's path
#   bash hooks/install.sh --statusline  # also wire up the statusline badge (if none)

set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(cd -- "$script_dir/.." && pwd)
claude_dir="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
settings="$claude_dir/settings.json"

configure_statusline=0
for arg in "$@"; do
  [ "$arg" = "--statusline" ] && configure_statusline=1
done

mkdir -p "$claude_dir"
[ -f "$settings" ] || echo '{}' > "$settings"

if ! command -v node >/dev/null 2>&1; then
  echo "shakespeare: node is required but was not found on PATH." >&2
  exit 1
fi

activate_cmd="node \"$repo_root/hooks/shakespeare-activate.js\""
tracker_cmd="node \"$repo_root/hooks/shakespeare-mode-tracker.js\""
statusline_cmd="bash \"$repo_root/hooks/shakespeare-statusline.sh\""

node - "$settings" "$activate_cmd" "$tracker_cmd" "$statusline_cmd" "$configure_statusline" <<'NODE'
const fs = require('fs');
const [,, settingsPath, activateCmd, trackerCmd, statuslineCmd, configureStatusline] = process.argv;

const settings = JSON.parse(fs.readFileSync(settingsPath, 'utf8'));
settings.hooks = settings.hooks || {};

function ensureHook(eventName, cmd, statusMessage) {
  const arr = settings.hooks[eventName] = settings.hooks[eventName] || [];
  const alreadyWired = arr.some(group =>
    (group.hooks || []).some(h => h.command === cmd)
  );
  if (alreadyWired) return false;
  arr.push({
    hooks: [{ type: 'command', command: cmd, timeout: 5, statusMessage }],
  });
  return true;
}

let changed = false;
if (ensureHook('SessionStart', activateCmd, 'Loading shakespeare mode...')) changed = true;
if (ensureHook('UserPromptSubmit', trackerCmd, 'Tracking shakespeare mode...')) changed = true;

if (configureStatusline === '1') {
  if (!settings.statusLine) {
    settings.statusLine = { type: 'command', command: statuslineCmd };
    changed = true;
  }
}

if (changed) fs.writeFileSync(settingsPath, JSON.stringify(settings, null, 2) + '\n');
console.log(changed ? 'shakespeare: hooks installed.' : 'shakespeare: already installed, nothing to do.');
NODE
