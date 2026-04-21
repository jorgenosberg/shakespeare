---
description: Review a diff or PR with ornate Elizabethan comments
argument-hint: "[pr-number|branch|--staged]"
---

Load the guidance in `skills/shakespeare-review/SKILL.md` and follow it for
this turn only.

Target: $ARGUMENTS (if empty, review staged changes with `git diff --cached`;
if a number is given, review that PR with `gh pr diff`; if a branch name,
`git diff main...$ARGUMENTS`).

Return findings in the file:line format defined in the skill, grouped by
severity, highest first. End with a one-line verdict.
