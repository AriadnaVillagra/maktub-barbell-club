#!/usr/bin/env node
// SessionStart hook: prints the pending reminders of .claude/REMINDERS.md into the session context.
// Prints nothing when the file is missing or empty, so it costs no tokens.

import { readFileSync } from 'node:fs';
import path from 'node:path';

const root = path.resolve(process.env.CLAUDE_PROJECT_DIR || process.cwd());

function readReminders() {
  try {
    return readFileSync(path.join(root, '.claude', 'REMINDERS.md'), 'utf8').trim();
  } catch {
    return '';
  }
}

const reminders = readReminders();
if (reminders) {
  process.stdout.write(
    `Pending reminders from .claude/REMINDERS.md. Tell the developer once, then delete each delivered item (leave the file empty when none remain):\n${reminders}\n`,
  );
}
