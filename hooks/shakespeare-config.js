// shakespeare — shared hook helpers
//
// Flag file lives at $CLAUDE_CONFIG_DIR/.shakespeare-active and contains the
// active mode as a single line (e.g. "full", "bard", "sonnet"). Other hooks
// read and write it. Statusline reads it to render the badge.

const fs = require('fs');
const path = require('path');
const os = require('os');

const VALID_MODES = new Set([
  'off',
  'lite',
  'full',
  'bard',
  'sonnet',
  'prose',
  'commit',
  'review',
]);

const DEFAULT_MODE = 'full';

function getClaudeDir() {
  return process.env.CLAUDE_CONFIG_DIR || path.join(os.homedir(), '.claude');
}

function getFlagPath() {
  return path.join(getClaudeDir(), '.shakespeare-active');
}

function getSettingsPath() {
  return path.join(getClaudeDir(), 'settings.json');
}

// Read persisted mode from flag file; fall back to default.
function readMode() {
  try {
    const raw = fs.readFileSync(getFlagPath(), 'utf8').trim();
    if (VALID_MODES.has(raw)) return raw;
  } catch (_) {}
  return DEFAULT_MODE;
}

function getDefaultMode() {
  // Allow an override via env, otherwise persisted, otherwise DEFAULT_MODE.
  const env = process.env.SHAKESPEARE_MODE;
  if (env && VALID_MODES.has(env)) return env;
  return readMode();
}

// Write flag atomically. Refuse to follow symlinks to avoid an attacker
// pointing the flag path elsewhere.
function safeWriteFlag(flagPath, mode) {
  if (!VALID_MODES.has(mode)) return false;
  try {
    try {
      const st = fs.lstatSync(flagPath);
      if (st.isSymbolicLink()) fs.unlinkSync(flagPath);
    } catch (_) {}
    const tmp = flagPath + '.tmp';
    fs.writeFileSync(tmp, mode + '\n', { mode: 0o600 });
    fs.renameSync(tmp, flagPath);
    return true;
  } catch (_) {
    return false;
  }
}

function isValidMode(mode) {
  return VALID_MODES.has(mode);
}

module.exports = {
  VALID_MODES,
  DEFAULT_MODE,
  getClaudeDir,
  getFlagPath,
  getSettingsPath,
  getDefaultMode,
  readMode,
  safeWriteFlag,
  isValidMode,
};
