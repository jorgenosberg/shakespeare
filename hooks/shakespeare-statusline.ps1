# shakespeare — statusline badge (PowerShell).
#
# Reads $env:CLAUDE_CONFIG_DIR/.shakespeare-active and prints a badge.
# Composes with $env:SHAKESPEARE_STATUSLINE_INNER if set.

$ErrorActionPreference = 'SilentlyContinue'

# Drain stdin (JSON payload from Claude Code) without echoing it.
if (-not [Console]::IsInputRedirected) { } else { [Console]::In.ReadToEnd() | Out-Null }

$claudeDir = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $HOME '.claude' }
$flagPath  = Join-Path $claudeDir '.shakespeare-active'

$mode = ''
if (Test-Path $flagPath) {
    $mode = (Get-Content -Raw -LiteralPath $flagPath).Trim()
}

$valid = @('lite','full','bard','sonnet','prose','commit','review')
$badge = ''
if ($valid -contains $mode) {
    $badge = "[BARD:$($mode.ToUpper())]"
}

$inner = ''
if ($env:SHAKESPEARE_STATUSLINE_INNER_FILE -and (Test-Path $env:SHAKESPEARE_STATUSLINE_INNER_FILE)) {
    try {
        $inner = (& $env:SHAKESPEARE_STATUSLINE_INNER_FILE) -join ''
    } catch {}
} elseif ($env:SHAKESPEARE_STATUSLINE_INNER) {
    try {
        $inner = (Invoke-Expression $env:SHAKESPEARE_STATUSLINE_INNER) -join ''
    } catch {}
}

if ($badge -and $inner) {
    Write-Host "$badge $inner" -NoNewline
} elseif ($badge) {
    Write-Host $badge -NoNewline
} elseif ($inner) {
    Write-Host $inner -NoNewline
}
