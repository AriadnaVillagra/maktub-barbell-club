#!/usr/bin/env node
// Stop hook: appends the token usage of new assistant messages (main session and
// subagents) to the USAGE_LOG file, tagged with the git branch, stage, item and entry.

import { execFileSync } from 'node:child_process';
import { appendFile, readFile, readdir } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import {
  EXCLUDED_FOLDERS,
  attributeMessage,
  findInvocations,
  findWrites,
  parseTranscript,
  resolveEntry,
} from './usage-attribution.mjs';

const scriptDir = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(process.env.CLAUDE_PROJECT_DIR || process.cwd());

// Same lookup as the tracker: settings.json env, then process env, then default.
const settingsEnv = await readFile(path.join(root, '.claude', 'settings.json'), 'utf8')
  .then((text) => JSON.parse(text).env ?? {})
  .catch(() => ({}));
const USAGE_LOG = path.resolve(
  root,
  settingsEnv.USAGE_LOG || process.env.USAGE_LOG || '.claude/usage.local.jsonl'
);
const ACTIVE_WORK_ROOT = settingsEnv.ACTIVE_WORK_ROOT || process.env.ACTIVE_WORK_ROOT || '.plans';

async function readLines(file) {
  try {
    return (await readFile(file, 'utf8')).split('\n').filter(Boolean);
  } catch (error) {
    if (error.code === 'ENOENT') return [];
    throw error;
  }
}

async function activeFolders() {
  try {
    const entries = await readdir(path.resolve(root, ACTIVE_WORK_ROOT), { withFileTypes: true });
    return new Set(entries.filter((e) => e.isDirectory() && !EXCLUDED_FOLDERS.has(e.name)).map((e) => e.name));
  } catch (error) {
    if (error.code === 'ENOENT') return new Set();
    throw error;
  }
}

async function readProgress(item) {
  try {
    return await readFile(path.resolve(root, ACTIVE_WORK_ROOT, item, 'progress.md'), 'utf8');
  } catch (error) {
    if (error.code === 'ENOENT') return '';
    throw error;
  }
}

async function subagentFiles(transcriptPath) {
  const subagentsDir = path.join(transcriptPath.replace(/\.jsonl$/, ''), 'subagents');
  let subagents = [];
  try {
    subagents = (await readdir(subagentsDir))
      .filter((name) => name.endsWith('.jsonl'))
      .map((name) => path.join(subagentsDir, name));
  } catch (error) {
    if (error.code !== 'ENOENT') throw error;
  }
  return subagents;
}

// A message is split across several lines; the last line carries its final usage,
// the first one its position.
function collectMessages(messages, entries, main) {
  entries.forEach((entry, index) => {
    const message = entry?.message;
    if (entry?.type !== 'assistant' || !message?.id || !message.usage) return;
    const first = messages.get(message.id) ?? { index, main };
    messages.set(message.id, { entry, message, index: first.index, main: first.main });
  });
}

function currentBranch() {
  try {
    return execFileSync('git', ['branch', '--show-current'], { cwd: root, encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] }).trim() || 'detached';
  } catch {
    return 'unknown';
  }
}

async function main() {
  let raw = '';
  for await (const chunk of process.stdin) raw += chunk;
  const { session_id: session, transcript_path: transcriptPath } = JSON.parse(raw);
  if (!transcriptPath) return;

  const logged = new Set(
    (await readLines(USAGE_LOG))
      .map((line) => {
        try {
          return JSON.parse(line);
        } catch {
          return null;
        }
      })
      .filter((record) => record?.session === session)
      .map((record) => record.id)
  );

  const mainEntries = parseTranscript(await readLines(transcriptPath));
  const messages = new Map();
  collectMessages(messages, mainEntries, true);
  for (const file of await subagentFiles(transcriptPath)) {
    collectMessages(messages, parseTranscript(await readLines(file)), false);
  }
  const branch = currentBranch();
  const ts = new Date().toISOString();
  const context = {
    invocations: findInvocations(mainEntries),
    writes: findWrites(mainEntries),
    activeFolders: await activeFolders(),
    currentBranch: branch,
    root,
    activeWorkRoot: ACTIVE_WORK_ROOT,
  };
  const entryByItem = new Map();
  const entryOf = async (item) => {
    if (!item) return '';
    if (!entryByItem.has(item)) entryByItem.set(item, resolveEntry(await readProgress(item)));
    return entryByItem.get(item);
  };

  const pending = [...messages.values()].filter(({ message }) => !logged.has(message.id));
  const records = [];
  for (const { entry, message, index, main } of pending) {
    const { stage, item } = attributeMessage(
      { index, main, timestamp: entry.timestamp, gitBranch: entry.gitBranch },
      context
    );
    records.push({
      ts,
      session,
      branch,
      stage,
      item,
      entry: await entryOf(item),
      id: message.id,
      model: message.model,
      subagent: Boolean(entry.isSidechain || entry.agentId),
      input: message.usage.input_tokens ?? 0,
      cacheWrite: message.usage.cache_creation_input_tokens ?? 0,
      cacheRead: message.usage.cache_read_input_tokens ?? 0,
      output: message.usage.output_tokens ?? 0,
    });
  }

  if (records.length) {
    await appendFile(USAGE_LOG, records.map((record) => JSON.stringify(record)).join('\n') + '\n');
    execFileSync(process.execPath, [path.join(scriptDir, 'generate-project-tracker.mjs')], {
      cwd: root,
      env: { ...process.env, CLAUDE_PROJECT_DIR: root },
      stdio: ['ignore', 'ignore', 'pipe'],
    });
  }
}

// Exit code 2 would block Claude from stopping, so failures exit with 1.
main().catch((error) => {
  const detail = error?.stderr?.toString().trim() || error?.message || String(error);
  process.stderr.write(`log-usage failed: ${detail}\n`);
  process.exit(1);
});
