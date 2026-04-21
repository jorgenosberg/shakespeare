# Statusline integration

The active mode lives in a single flag file at
`$CLAUDE_CONFIG_DIR/.shakespeare-active` (default `~/.claude/.shakespeare-active`).
It contains one line, for example `full`, `bard`, or `sonnet`. Any prompt
tool that can read a file can render the badge.

All the presets below hide themselves when the flag file is missing or
empty, so nothing appears in your prompt when you aren't in shakespeare
mode.

## Claude Code's built-in statusLine

Two modes, picked at install time.

### No existing statusLine

```bash
bash hooks/install.sh --statusline
# or
powershell -File hooks\install.ps1 -Statusline
```

Sets `statusLine.command` in `settings.json` to this repo's
`shakespeare-statusline.sh`/`.ps1`. The badge appears on its own.

### Already using a custom statusLine (starship-as-statusline, p10k dump, custom script)

```bash
bash hooks/install.sh --wrap-statusline
# or
powershell -File hooks\install.ps1 -WrapStatusline
```

The installer backs up your existing `statusLine` object to
`_shakespeareStatusLineBackup` in `settings.json`, writes your original
command verbatim to `$CLAUDE_CONFIG_DIR/shakespeare-statusline-inner.sh`
(or `.ps1`), and swaps `statusLine.command` to our wrapper. The wrapper
prepends the badge, then appends your original output. Uninstall restores
everything.

## Shell prompts

Drop-in presets live in `presets/`. Each reads the flag file and prints
only when a mode is set.

| Tool | File | How to install |
|------|------|----------------|
| Starship | `presets/starship.toml` | Append block to `~/.config/starship.toml`, then add `$custom` to your `format = ...` line |
| Powerlevel10k | `presets/powerlevel10k.zsh` | `source` it from `~/.p10k.zsh`, then add `shakespeare` to `POWERLEVEL9K_LEFT_PROMPT_ELEMENTS` (or `..._RIGHT_...`) |
| Oh My Posh | `presets/oh-my-posh.json` | Merge the segment into a block's `segments` array in your theme JSON |
| tmux | `presets/tmux.conf` | Append block to `~/.tmux.conf`, then `tmux source ~/.tmux.conf` |
| bash PS1 | `presets/bash-prompt.sh` | Append `source /path/to/presets/bash-prompt.sh` to `~/.bashrc` |
| zsh PROMPT | `presets/zsh-prompt.zsh` | Append `source /path/to/presets/zsh-prompt.zsh` to `~/.zshrc` |

## Rolling your own

The flag file is the whole contract. Read it, uppercase it, wrap it:

```bash
flag="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/.shakespeare-active"
if [ -s "$flag" ]; then
  mode=$(tr -d '[:space:]' < "$flag" | tr '[:lower:]' '[:upper:]')
  [ -n "$mode" ] && printf '[BARD:%s]' "$mode"
fi
```

Or in PowerShell:

```powershell
$flag = Join-Path ($env:CLAUDE_CONFIG_DIR ?? (Join-Path $HOME '.claude')) '.shakespeare-active'
if (Test-Path $flag) {
  $mode = (Get-Content -Raw $flag).Trim()
  if ($mode) { "[BARD:$($mode.ToUpper())]" }
}
```

## When things don't show up

- `cat ~/.claude/.shakespeare-active` — does the flag exist and contain a mode?
- If the flag is missing, run `/shakespeare full` (or any level) to set it,
  then open a new terminal so your prompt tool picks it up.
- Check the preset's `when`/guard so it isn't hiding unconditionally.
- Starship: confirm `$custom` (or `$custom.shakespeare`) is in `format`.
- Powerlevel10k: confirm `shakespeare` is in your prompt elements list.
- Claude Code statusLine: `cat ~/.claude/settings.json | jq .statusLine`.
