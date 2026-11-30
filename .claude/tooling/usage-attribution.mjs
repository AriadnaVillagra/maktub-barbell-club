// Pure helpers for log-usage.mjs: attribute usage messages to a workflow stage,
// an item of ACTIVE_WORK_ROOT and its in-progress tracker entry.

import path from 'node:path';

export const EXCLUDED_FOLDERS = new Set(['archive', 'done']);
const WORKFLOW_SKILL = /^workflow-[a-z-]+$/;
const COMMAND_START = /^\s*<command-(name|message)>/;
const COMMAND_NAME = /<command-name>\/(workflow-[a-z-]+)<\/command-name>/;
const COMMAND_ARGS = /<command-args>([\s\S]*?)<\/command-args>/;
const WRITE_TOOLS = new Set(['Write', 'Edit', 'MultiEdit']);

// Keeps line positions: unparsable lines become null.
export function parseTranscript(lines) {
  return lines.map((line) => {
    try {
      return JSON.parse(line);
    } catch {
      return null;
    }
  });
}

function toolUses(entry) {
  const content = entry?.type === 'assistant' && !entry.isSidechain ? entry.message?.content : null;
  return Array.isArray(content) ? content.filter((block) => block?.type === 'tool_use') : [];
}

function typedInvocation(entry) {
  const content = entry?.message?.content;
  if (entry?.type !== 'user' || entry.isMeta || entry.isSidechain) return null;
  if (typeof content !== 'string' || !COMMAND_START.test(content)) return null;
  const name = content.match(COMMAND_NAME)?.[1];
  return name ? { skill: name, args: content.match(COMMAND_ARGS)?.[1] ?? '' } : null;
}

// Workflow invocations of the main transcript, typed or through the Skill tool.
export function findInvocations(entries) {
  const invocations = [];
  entries.forEach((entry, index) => {
    const found = [typedInvocation(entry)];
    for (const block of toolUses(entry)) {
      if (block.name === 'Skill' && typeof block.input?.skill === 'string') {
        found.push({ skill: block.input.skill, args: block.input.args });
      }
    }
    for (const invocation of found) {
      if (!invocation || !WORKFLOW_SKILL.test(invocation.skill)) continue;
      invocations.push({
        index,
        timestamp: entry.timestamp ?? '',
        stage: invocation.skill.slice('workflow-'.length),
        args: typeof invocation.args === 'string' ? invocation.args : '',
      });
    }
  });
  return invocations;
}

export function findWrites(entries) {
  return entries.flatMap((entry, index) =>
    toolUses(entry)
      .filter((block) => WRITE_TOOLS.has(block.name) && typeof block.input?.file_path === 'string')
      .map((block) => ({ index, filePath: block.input.file_path }))
  );
}

export function itemFromArgs(args = '') {
  const token = args.trim().split(/\s+/)[0] ?? '';
  return path.posix.basename(token.replace(/\\/g, '/').replace(/\/+$/, ''));
}

// Folder x of a file under <root>/<activeWorkRoot>/<x>/, or ''.
export function itemFromPath(filePath, { root, activeWorkRoot }) {
  const rel = path.relative(path.resolve(root, activeWorkRoot), path.resolve(root, filePath));
  const parts = rel.split(path.sep);
  if (path.isAbsolute(rel) || parts[0] === '..' || parts.length < 2) return '';
  return parts[0];
}

// First candidate that names an active folder: args, branch (or its leaf), a written path, the only folder.
export function resolveItem({ args = '', branch = '', writtenItems = [], activeFolders }) {
  const candidates = [itemFromArgs(args), branch, branch.split('/').pop(), ...writtenItems];
  const isActive = (x) => Boolean(x) && !EXCLUDED_FOLDERS.has(x) && activeFolders.has(x);
  const found = candidates.find(isActive);
  if (found) return found;
  const active = [...activeFolders].filter((x) => !EXCLUDED_FOLDERS.has(x));
  return active.length === 1 ? active[0] : '';
}

// The in-progress entry of a progress.md; the task when several are in progress.
export function resolveEntry(progressMarkdown) {
  if (!progressMarkdown) return '';
  const inProgress = [];
  for (const line of progressMarkdown.split('\n')) {
    const cells = line.trim().replace(/^\||\|$/g, '').split('|').map((cell) => cell.trim());
    if (/^(story|task|issue)-\d/.test(cells[0] ?? '') && cells[2]?.toLowerCase() === 'in-progress') {
      inProgress.push(cells[0]);
    }
  }
  if (inProgress.length < 2) return inProgress[0] ?? '';
  return inProgress.find((id) => id.startsWith('task-')) ?? inProgress[0];
}

// Main-transcript messages compare by position, subagent messages by timestamp.
export function invocationFor({ index, timestamp, main }, invocations) {
  if (main) return invocations.findLast((invocation) => invocation.index < index) ?? null;
  const time = Date.parse(timestamp);
  if (Number.isNaN(time)) return null;
  return invocations.findLast((invocation) => Date.parse(invocation.timestamp) <= time) ?? null;
}

export function attributeMessage(message, { invocations, writes, activeFolders, currentBranch, root, activeWorkRoot }) {
  const invocation = invocationFor(message, invocations);
  if (!invocation) return { stage: '', item: '' };
  const next = invocations.find((other) => other.index > invocation.index)?.index ?? Infinity;
  const writtenItems = writes
    .filter((write) => write.index > invocation.index && write.index < next)
    .map((write) => itemFromPath(write.filePath, { root, activeWorkRoot }));
  const item = resolveItem({
    args: invocation.args,
    branch: message.gitBranch || currentBranch || '',
    writtenItems,
    activeFolders,
  });
  return { stage: invocation.stage, item };
}
