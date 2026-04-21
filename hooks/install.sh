#!/usr/bin/env bash
# shakespeare — standalone hook installer (bash).
#
# Merges SessionStart + UserPromptSubmit hooks into $CLAUDE_CONFIG_DIR/settings.json
# so the plugin works without the Claude Code plugin marketplace. Uses node to
# read/write JSON (node is already required for the hooks themselves).
#
# Usage:
#   bash hooks/install.sh                    # hooks only
#   bash hooks/install.sh --statusline       # add statusline if none configured
#   bash hooks/install.sh --wrap-statusline  # wrap existing statusline (prepends badge)

set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(cd -- "$script_dir/.." && pwd)
claude_dir="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
settings="$claude_dir/settings.json"
inner_file="$claude_dir/shakespeare-statusline-inner.sh"

configure_statusline=0
wrap_statusline=0
for arg in "$@"; do
  case "$arg" in
    --statusline)       configure_statusline=1 ;;
    --wrap-statusline)  wrap_statusline=1 ;;
  esac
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
statusline_cmd_wrapped="SHAKESPEARE_STATUSLINE_INNER_FILE=\"$inner_file\" bash \"$repo_root/hooks/shakespeare-statusline.sh\""

node - "$settings" "$activate_cmd" "$tracker_cmd" "$statusline_cmd" "$statusline_cmd_wrapped" "$inner_file" "$configure_statusline" "$wrap_statusline" <<'NODE'
const fs = require('fs');
const [,, settingsPath, activateCmd, trackerCmd, statuslineCmd, statuslineCmdWrapped,
       innerFile, configureStatusline, wrapStatusline] = process.argv;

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

function currentlyOurs(sl) {
  return sl && typeof sl.command === 'string' &&
    (sl.command.includes('shakespeare-statusline.sh') ||
     sl.command.includes('shakespeare-statusline.ps1'));
}

if (configureStatusline === '1') {
  if (!settings.statusLine) {
    settings.statusLine = { type: 'command', command: statuslineCmd };
    changed = true;
  } else if (!currentlyOurs(settings.statusLine)) {
    console.log('shakespeare: existing statusLine detected. Skipping --statusline.');
    console.log('            pass --wrap-statusline to compose, or see presets/ for starship/p10k/tmux/etc.');
  }
}

if (wrapStatusline === '1') {
  if (!settings.statusLine) {
    settings.statusLine = { type: 'command', command: statuslineCmd };
    changed = true;
  } else if (currentlyOurs(settings.statusLine)) {
    // Already ours. If it already wraps, nothing to do; else a prior plain install — upgrade.
    if (settings.statusLine.command !== statuslineCmdWrapped && fs.existsSync(innerFile)) {
      settings.statusLine.command = statuslineCmdWrapped;
      changed = true;
    }
  } else {
    const original = settings.statusLine;
    const originalCmd = typeof original.command === 'string' ? original.command : '';
    if (!originalCmd) {
      console.log('shakespeare: existing statusLine has no string command. Skipping wrap.');
    } else {
      // Back up original object, write inner script, swap command.
      settings._shakespeareStatusLineBackup = JSON.parse(JSON.stringify(original));
      const shebang = '#!/usr/bin/env bash\n';
      const body = originalCmd.trim().replace(/\r\n?/g, '\n') + '\n';
      fs.writeFileSync(innerFile, shebang + body, { mode: 0o700 });
      settings.statusLine = {
        type: 'command',
        command: statuslineCmdWrapped,
      };
      changed = true;
    }
  }
}

if (changed) fs.writeFileSync(settingsPath, JSON.stringify(settings, null, 2) + '\n');
console.log(changed ? 'shakespeare: hooks installed.' : 'shakespeare: already installed, nothing to do.');
NODE
