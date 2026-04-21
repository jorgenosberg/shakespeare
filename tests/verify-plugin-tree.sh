#!/usr/bin/env bash
# Verify that the plugin tree is wired correctly:
#   - Claude plugin manifests are valid JSON
#   - Codex plugin bundle has symlinks that resolve to real SKILL.md files
#   - Every skill directory has a SKILL.md with a `name:` frontmatter field
#   - The copilot and AGENTS instruction files are present

set -eu

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cd "$repo_root"

pass=0
fail=0

check() {
  local label="$1"; shift
  if "$@"; then
    printf 'ok    %s\n' "$label"
    pass=$((pass + 1))
  else
    printf 'FAIL  %s\n' "$label"
    fail=$((fail + 1))
  fi
}

json_valid() {
  node -e "JSON.parse(require('fs').readFileSync('$1','utf8'))" >/dev/null 2>&1
}

skill_has_name() {
  grep -E '^name:\s*\S' "$1" >/dev/null 2>&1
}

symlink_resolves() {
  [ -L "$1" ] && [ -f "$1/SKILL.md" ]
}

echo "== Claude plugin manifests =="
check "claude-plugin/plugin.json valid JSON"      json_valid .claude-plugin/plugin.json
check "claude-plugin/marketplace.json valid JSON" json_valid .claude-plugin/marketplace.json
check "agents/plugins/marketplace.json valid JSON" json_valid .agents/plugins/marketplace.json

echo
echo "== Codex plugin bundle =="
check "codex plugin.json valid JSON" json_valid plugins/shakespeare/.codex-plugin/plugin.json
for s in shakespeare shakespeare-commit shakespeare-review shakespeare-help expand; do
  check "codex bundle symlink resolves: $s" symlink_resolves "plugins/shakespeare/skills/$s"
done

echo
echo "== Top-level skills =="
for dir in skills/*/; do
  check "skill has name: $(basename "$dir")" skill_has_name "${dir}SKILL.md"
done

echo
echo "== Agent instruction files =="
check ".github/copilot-instructions.md present" test -f .github/copilot-instructions.md
check "AGENTS.md present"                        test -f AGENTS.md

echo
echo "== Hooks =="
for h in shakespeare-activate.js shakespeare-mode-tracker.js shakespeare-config.js \
         shakespeare-statusline.sh shakespeare-statusline.ps1 \
         install.sh install.ps1 uninstall.sh uninstall.ps1; do
  check "hook file present: $h" test -f "hooks/$h"
done

echo
echo "---"
printf '%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
