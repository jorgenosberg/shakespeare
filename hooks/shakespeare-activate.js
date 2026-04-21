#!/usr/bin/env node
// shakespeare — Claude Code SessionStart activation hook.
//
// On every session start:
//   1. Write the current mode to $CLAUDE_CONFIG_DIR/.shakespeare-active.
//   2. Emit the filtered ruleset as hidden SessionStart context so the
//      model actually behaves in the chosen register.
//
// Reads skills/shakespeare/SKILL.md at runtime so edits to the source of
// truth propagate without duplicating text here.

const fs = require('fs');
const path = require('path');
const {
  getFlagPath,
  getDefaultMode,
  safeWriteFlag,
} = require('./shakespeare-config');

const flagPath = getFlagPath();
const mode = getDefaultMode();

// "off" — tear down the flag and stay silent.
if (mode === 'off') {
  try { fs.unlinkSync(flagPath); } catch (_) {}
  process.stdout.write('OK');
  process.exit(0);
}

safeWriteFlag(flagPath, mode);

// Independent skills (commit/review) ship their own SKILL.md; the activation
// hook should not try to emit the main ruleset when one of those is active.
const INDEPENDENT_MODES = new Set(['commit', 'review']);
if (INDEPENDENT_MODES.has(mode)) {
  process.stdout.write(
    `SHAKESPEARE MODE ACTIVE — level: ${mode}. Behavior defined by /shakespeare-${mode} skill.`
  );
  process.exit(0);
}

// Read SKILL.md — source of truth.
// Plugin install:   __dirname = <plugin_root>/hooks/
//                   SKILL.md  = <plugin_root>/skills/shakespeare/SKILL.md
// Standalone copy:  __dirname = <config_dir>/hooks/ (SKILL.md absent)
let skillContent = '';
try {
  skillContent = fs.readFileSync(
    path.join(__dirname, '..', 'skills', 'shakespeare', 'SKILL.md'),
    'utf8'
  );
} catch (_) {}

let output;

if (skillContent) {
  // Strip YAML frontmatter.
  const body = skillContent.replace(/^---[\s\S]*?---\s*/, '');

  // Filter intensity table + example lines to the active level only.
  // Intensity rows start with `| **level** |`.
  // Example rows start with `- **level**:` (bold) or `- level:` (plain).
  const filtered = body.split('\n').reduce((acc, line) => {
    const tableRow = line.match(/^\|\s*\*\*(\S+?)\*\*\s*\|/);
    if (tableRow) {
      if (tableRow[1] === mode) acc.push(line);
      return acc;
    }

    const exampleBold = line.match(/^-\s+\*\*(\S+?)\*\*:\s/);
    if (exampleBold) {
      if (exampleBold[1] === mode) acc.push(line);
      return acc;
    }

    const examplePlain = line.match(/^-\s+(\S+?):\s/);
    if (examplePlain && ['lite', 'full', 'bard', 'sonnet', 'prose'].includes(examplePlain[1])) {
      if (examplePlain[1] === mode) acc.push(line);
      return acc;
    }

    acc.push(line);
    return acc;
  }, []).join('\n');

  output = `SessionStart:startup hook success: SHAKESPEARE MODE ACTIVE — level: ${mode}\n\n${filtered}`;
} else {
  // Fallback when SKILL.md is not co-located (standalone install).
  output = [
    `SessionStart:startup hook success: SHAKESPEARE MODE ACTIVE — level: ${mode}`,
    '',
    'Respond in Early Modern English. Keep code, errors, paths, and technical',
    'terms exact. Flourish only the prose around them.',
    '',
    'Add: archaic pronouns (thou/thee/thy/thine), verb endings (-eth/-est),',
    'interjections (hark, lo, verily, prithee), poetic contractions (\'tis, o\'er,',
    'ne\'er). Inverted syntax welcome.',
    '',
    'Never alter: code blocks, quoted errors, file paths, CLI commands, URLs,',
    'identifiers, tables.',
    '',
    'Drop Shakespeare for: security warnings, irreversible ops, exact error',
    'quotation, multi-step procedures. Resume after.',
    '',
    'Off: user says "stop shakespeare" or "normal mode".',
  ].join('\n');
}

process.stdout.write(output);
