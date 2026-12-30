// Shared input, output and path helpers for the guard hooks in .claude/settings.json.

import { readFileSync } from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const toolingDir = path.dirname(fileURLToPath(import.meta.url));
export const projectRoot = path.resolve(toolingDir, '..', '..');

export function readHookInput() {
  try {
    return JSON.parse(readFileSync(0, 'utf8'));
  } catch {
    return {};
  }
}

export function readHookContext(name) {
  return readFileSync(path.join(toolingDir, 'hook-context', name), 'utf8').trim();
}

// decision: 'deny' | 'ask' | undefined (no permission change, context only).
export function respond(eventName, { decision, reason, context }) {
  const output = { hookEventName: eventName };
  if (decision) {
    output.permissionDecision = decision;
    output.permissionDecisionReason = reason;
  }
  if (context) output.additionalContext = context;
  process.stdout.write(JSON.stringify({ hookSpecificOutput: output }));
  process.exit(0);
}

const DECISION_RANK = { deny: 2, ask: 1 };

// results: { decision, reason, context } or null, one per check. Responds with the strictest decision.
export function respondWithStrictest(eventName, results) {
  const found = results.filter(Boolean);
  const strictest = Math.max(0, ...found.map((result) => DECISION_RANK[result.decision] || 0));
  const decision = Object.keys(DECISION_RANK).find((name) => DECISION_RANK[name] === strictest);
  const reasons = [...new Set(found.filter((result) => result.decision === decision).map((result) => result.reason))];
  const context = found.map((result) => result.context).filter(Boolean).join('\n\n');
  if (decision || context) respond(eventName, { decision, reason: reasons.join(' '), context: context || undefined });
}

function removeQuotedText(command) {
  return command
    .replace(/<<-?\s*['"]?(\w+)['"]?[^\n]*\n[\s\S]*?\n\s*\1\b/g, '')
    .replace(/@'[\s\S]*?\n'@|@"[\s\S]*?\n"@/g, '""')
    .replace(/"(?:\\.|[^"\\])*"|'[^']*'/g, '""');
}

function dropLeadingAssignments(tokens) {
  const commandIndex = tokens.findIndex((token) => !/^\w+=/.test(token));
  return commandIndex === -1 ? [] : tokens.slice(commandIndex);
}

// Splits a shell command into the tokens of each simple command, without quoted text or leading VAR=value.
export function splitCommandSegments(command) {
  return removeQuotedText(command)
    .split(/&&|\|\||[;|\n]/)
    .map((segment) => segment.trim().split(/\s+/).filter(Boolean))
    .map(dropLeadingAssignments)
    .filter((tokens) => tokens.length > 0);
}

function toComparable(filePath) {
  const normalized = filePath.replace(/\\/g, '/').replace(/\/+$/, '');
  return process.platform === 'win32' ? normalized.toLowerCase() : normalized;
}

// Resolves Git Bash (/d/...), home (~, $HOME) and relative paths. Returns null when unmappable.
export function resolveShellPath(rawPath, cwd) {
  let candidate = rawPath.replace(/^(~|\$HOME|\$env:USERPROFILE)(?=$|[\\/])/i, os.homedir());
  if (process.platform === 'win32') {
    const driveMatch = candidate.match(/^\/([a-zA-Z])(\/.*)?$/);
    if (driveMatch) candidate = `${driveMatch[1]}:${driveMatch[2] || '/'}`;
    else if (candidate.startsWith('/')) return null;
  }
  return path.resolve(cwd || projectRoot, candidate);
}

export function isInside(filePath, parentPath) {
  if (!filePath || !parentPath) return false;
  const child = toComparable(path.resolve(filePath));
  const parent = toComparable(path.resolve(parentPath));
  return child === parent || child.startsWith(`${parent}/`);
}

function loadAdditionalDirectories() {
  return ['settings.json', 'settings.local.json'].flatMap((name) => {
    try {
      const settings = JSON.parse(readFileSync(path.join(projectRoot, '.claude', name), 'utf8'));
      const directories = settings.permissions?.additionalDirectories;
      return Array.isArray(directories) ? directories.map((directory) => path.resolve(projectRoot, directory)) : [];
    } catch {
      return [];
    }
  });
}

const allowedRoots = [projectRoot, path.join(os.homedir(), '.claude', 'projects'), ...loadAdditionalDirectories()];

export function isAllowedLocation(filePath, input) {
  return [...allowedRoots, input.scratchpad_dir].some((root) => isInside(filePath, root));
}
