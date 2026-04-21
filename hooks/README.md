# Hooks

Claude Code runs these on session start and on each user prompt.

## What each file does

- `shakespeare-config.js` — shared helpers (flag path, mode parsing, atomic write).
- `shakespeare-activate.js` — `SessionStart` hook. Reads `skills/shakespeare/SKILL.md`, filters it to the active intensity level, and emits it as hidden session context.
- `shakespeare-mode-tracker.js` — `UserPromptSubmit` hook. Parses `/shakespeare <level>`, `bard mode`, `stop shakespeare`, etc., and updates the flag file.
- `shakespeare-statusline.sh` / `.ps1` — optional. Prints `[BARD:FULL]`-style badge in the Claude Code statusline.

## Standalone install (no plugin marketplace)

Requires `node` on `PATH`.

```bash
# macOS / Linux
bash hooks/install.sh              # hooks only
bash hooks/install.sh --statusline # hooks + statusline (only if none configured)
bash hooks/uninstall.sh

# Windows
powershell -File hooks\install.ps1
powershell -File hooks\install.ps1 -Statusline
powershell -File hooks\uninstall.ps1
```

The installer merges into `$CLAUDE_CONFIG_DIR/settings.json` (default
`~/.claude/settings.json`). Existing hook entries are preserved.

## Flag file

Active mode persists at `$CLAUDE_CONFIG_DIR/.shakespeare-active` as a single
line (`full`, `bard`, `sonnet`, ...). Delete it to reset to default.
