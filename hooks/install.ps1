# shakespeare — standalone hook installer (PowerShell).
# Merges SessionStart + UserPromptSubmit hooks into $CLAUDE_CONFIG_DIR/settings.json
# so the plugin works without the Claude Code plugin marketplace.
# Requires node on PATH.
#
# Usage:
#   powershell -File hooks/install.ps1
#   powershell -File hooks/install.ps1 -Statusline

param(
    [switch]$Statusline
)

$ErrorActionPreference = 'Stop'

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot  = Resolve-Path (Join-Path $scriptDir '..')
$claudeDir = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $HOME '.claude' }
$settings  = Join-Path $claudeDir 'settings.json'

if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
    Write-Error 'shakespeare: node is required but was not found on PATH.'
    exit 1
}

New-Item -ItemType Directory -Force -Path $claudeDir | Out-Null
if (-not (Test-Path $settings)) { '{}' | Set-Content -LiteralPath $settings }

$activateCmd   = "node `"$(Join-Path $repoRoot 'hooks\shakespeare-activate.js')`""
$trackerCmd    = "node `"$(Join-Path $repoRoot 'hooks\shakespeare-mode-tracker.js')`""
$statuslineCmd = "powershell -File `"$(Join-Path $repoRoot 'hooks\shakespeare-statusline.ps1')`""

$configFlag = if ($Statusline) { '1' } else { '0' }

$nodeScript = @'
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
'@

$nodeScript | node - $settings $activateCmd $trackerCmd $statuslineCmd $configFlag
