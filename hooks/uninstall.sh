#!/usr/bin/env bash
# shakespeare — standalone hook uninstaller (bash).
# Removes any hook entries whose command references this repo's hooks dir.

set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
claude_dir="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
settings="$claude_dir/settings.json"
flag="$claude_dir/.shakespeare-active"
inner_file="$claude_dir/shakespeare-statusline-inner.sh"

if [ ! -f "$settings" ]; then
  echo "shakespeare: no settings.json at $settings — nothing to uninstall."
  exit 0
fi

node - "$settings" "$script_dir" <<'NODE'
const fs = require('fs');
const [,, settingsPath, hooksDir] = process.argv;

const settings = JSON.parse(fs.readFileSync(settingsPath, 'utf8'));
let changed = false;

if (settings.hooks) {
  for (const event of Object.keys(settings.hooks)) {
    const groups = settings.hooks[event] || [];
    const filtered = groups
      .map(group => ({
        ...group,
        hooks: (group.hooks || []).filter(h => !(h.command || '').includes(hooksDir)),
      }))
      .filter(group => (group.hooks || []).length > 0);
    if (filtered.length !== groups.length ||
        filtered.some((g, i) => g.hooks.length !== (groups[i].hooks || []).length)) {
      changed = true;
    }
    if (filtered.length === 0) delete settings.hooks[event];
    else settings.hooks[event] = filtered;
  }
  if (Object.keys(settings.hooks).length === 0) delete settings.hooks;
}

if (settings.statusLine && typeof settings.statusLine.command === 'string' &&
    settings.statusLine.command.includes(hooksDir)) {
  if (settings._shakespeareStatusLineBackup) {
    settings.statusLine = settings._shakespeareStatusLineBackup;
    delete settings._shakespeareStatusLineBackup;
  } else {
    delete settings.statusLine;
  }
  changed = true;
}

if (changed) fs.writeFileSync(settingsPath, JSON.stringify(settings, null, 2) + '\n');
console.log(changed ? 'shakespeare: hooks removed.' : 'shakespeare: nothing to remove.');
NODE

rm -f "$flag" "$inner_file"
