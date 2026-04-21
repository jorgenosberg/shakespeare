# shakespeare — standalone hook uninstaller (PowerShell).

$ErrorActionPreference = 'Stop'

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$claudeDir = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $HOME '.claude' }
$settings  = Join-Path $claudeDir 'settings.json'
$flag      = Join-Path $claudeDir '.shakespeare-active'
$innerFile = Join-Path $claudeDir 'shakespeare-statusline-inner.ps1'

if (-not (Test-Path $settings)) {
    Write-Host "shakespeare: no settings.json at $settings — nothing to uninstall."
    exit 0
}

if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
    Write-Error 'shakespeare: node is required but was not found on PATH.'
    exit 1
}

$nodeScript = @'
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
    if (JSON.stringify(filtered) !== JSON.stringify(groups)) changed = true;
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
'@

$nodeScript | node - $settings $scriptDir

if (Test-Path $flag)      { Remove-Item -LiteralPath $flag      -Force }
if (Test-Path $innerFile) { Remove-Item -LiteralPath $innerFile -Force }
