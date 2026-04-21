#!/usr/bin/env node
// shakespeare — UserPromptSubmit mode tracker.
//
// Parses the user's prompt for explicit mode switches and updates the flag
// file so the next SessionStart activation (and the statusline) reflect the
// change. Emits a short confirmation as additional context when the mode
// does change, so the model sees the switch landed.
//
// Mode triggers:
//   /shakespeare [level]      — switch to level (default: full)
//   "shakespeare mode"        — switch to full
//   "bard mode"               — switch to bard
//   "sonnet mode"             — switch to sonnet
//   "stop shakespeare"        — off
//   "normal mode"             — off

const fs = require('fs');
const {
  getFlagPath,
  readMode,
  safeWriteFlag,
  isValidMode,
} = require('./shakespeare-config');

let payload = '';
try {
  payload = fs.readFileSync(0, 'utf8');
} catch (_) {
  process.exit(0);
}

let prompt = '';
try {
  const parsed = JSON.parse(payload);
  prompt = (parsed && parsed.prompt) || '';
} catch (_) {
  // Not JSON or empty — nothing to track.
  process.exit(0);
}

if (!prompt) process.exit(0);

const lower = prompt.toLowerCase();
let nextMode = null;

// "stop shakespeare" / "normal mode" wins over any other match.
if (/\bstop\s+shakespeare\b/.test(lower) || /\bnormal\s+mode\b/.test(lower)) {
  nextMode = 'off';
} else {
  const slash = prompt.match(/\/shakespeare(?:\s+(\S+))?/i);
  if (slash) {
    const arg = (slash[1] || 'full').toLowerCase();
    if (isValidMode(arg)) nextMode = arg;
    else if (arg === 'on') nextMode = 'full';
  } else if (/\bbard\s+mode\b/.test(lower)) {
    nextMode = 'bard';
  } else if (/\bsonnet\s+mode\b/.test(lower)) {
    nextMode = 'sonnet';
  } else if (/\bshakespeare\s+mode\b/.test(lower) || /\btalk\s+like\s+shakespeare\b/.test(lower)) {
    nextMode = 'full';
  }
}

if (!nextMode) process.exit(0);

const current = readMode();
if (nextMode === current) process.exit(0);

if (nextMode === 'off') {
  try { fs.unlinkSync(getFlagPath()); } catch (_) {}
  process.stdout.write('Shakespeare mode disabled. Plain English resumeth.');
  process.exit(0);
}

safeWriteFlag(getFlagPath(), nextMode);
process.stdout.write(`SHAKESPEARE MODE ACTIVE — level: ${nextMode}. Apply the rules defined in skills/shakespeare/SKILL.md for this level from this response onward.`);
