#!/usr/bin/env node
// PreToolUse hook for Bash and PowerShell: enforces the version-control and permission rules
// on the commands Claude runs.

import { execFileSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import path from 'node:path';
import {
  isAllowedLocation, projectRoot, readHookInput, resolveShellPath, respondWithStrictest, splitCommandSegments,
} from './hook-io.mjs';

const BRANCH_QUERY_FLAGS = new Set(['--list', '-l', '-a', '--all', '-r', '--remotes', '-v', '-vv', '--verbose',
  '--show-current', '--contains', '--no-contains', '--merged', '--no-merged', '--points-at', '--format', '--sort']);
const SEARCH_COMMANDS = new Set(['find', 'rg', 'grep', 'egrep', 'ls', 'tree', 'get-childitem', 'gci', 'dir']);
const PATTERN_FIRST_COMMANDS = new Set(['grep', 'egrep', 'rg']);
const PROTECTED_BRANCHES = new Set(['main', 'master']);
const AFK_MARKER = path.join(projectRoot, '.claude', 'afk.local.json');
const AFK_MAX_HOURS = 12;

// The unattended-run marker of the workflow policy. Valid only while unexpired and at most
// AFK_MAX_HOURS ahead; it relaxes the branch, commit and merge checks on the item's branches.
function readAfkItem() {
  try {
    const { item, expires } = JSON.parse(readFileSync(AFK_MARKER, 'utf8'));
    const remaining = Date.parse(expires) - Date.now();
    const valid = typeof item === 'string' && /^[a-z0-9]+(-[a-z0-9]+)*$/.test(item)
      && remaining > 0 && remaining <= AFK_MAX_HOURS * 3600 * 1000;
    return valid ? item : null;
  } catch {
    return null;
  }
}

function isAfkBranch(branch) {
  const item = readAfkItem();
  return Boolean(item && branch) && !PROTECTED_BRANCHES.has(branch)
    && (branch === item || branch.startsWith(`${item}--`));
}

// The merge target recorded on the unattended item's item.md, or null.
function readAfkMergeTarget() {
  const item = readAfkItem();
  if (!item) return null;
  const plansRoot = process.env.ACTIVE_WORK_ROOT || '.plans';
  try {
    const text = readFileSync(path.join(projectRoot, plansRoot, item, 'item.md'), 'utf8');
    return text.match(/^merge_target:\s*(\S+)\s*$/m)?.[1] ?? null;
  } catch {
    return null;
  }
}

// Temporary branches the harness creates for isolated subagents: never pushed, deleted once integrated.
const TEMPORARY_BRANCH = /^worktree-/;
// Staged task branches (<item>--<task id>): deletable without asking only with the safe flag, which git
// refuses while the branch holds unmerged work. The work branch itself is the developer's to delete.
const STAGED_BRANCH = /^[a-z0-9]+(-[a-z0-9]+)*--[a-z0-9-]+$/;
const FORCE_DELETE_FLAGS = ['-D', '-f', '--force'];

function readGitArguments(tokens, cwd) {
  let index = 1;
  let gitCwd = cwd;
  while (index < tokens.length && tokens[index].startsWith('-')) {
    if (tokens[index] === '-C') gitCwd = resolveShellPath(tokens[index + 1] || '.', cwd) || cwd;
    index += ['-C', '-c'].includes(tokens[index]) ? 2 : 1;
  }
  return { subcommand: tokens[index], args: tokens.slice(index + 1), gitCwd };
}

function runGit(args, cwd) {
  try {
    return execFileSync('git', args, { cwd, encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] }).trim();
  } catch {
    return '';
  }
}

function isSubagentWorktree(cwd) {
  const gitDir = runGit(['rev-parse', '--absolute-git-dir'], cwd);
  const commonDir = runGit(['rev-parse', '--path-format=absolute', '--git-common-dir'], cwd);
  return Boolean(gitDir && commonDir) && path.resolve(gitDir) !== path.resolve(commonDir);
}

function checkCommit(gitCwd) {
  if (isSubagentWorktree(gitCwd)) return null;
  const branch = runGit(['branch', '--show-current'], gitCwd);
  if (PROTECTED_BRANCHES.has(branch)) {
    return { decision: 'deny', reason: `version-control.md: never commit to ${branch}. Stop and tell the developer.` };
  }
  if (isAfkBranch(branch)) return null;
  return {
    decision: 'ask',
    reason: `Commit on "${branch}". version-control.md: commit only with explicit authorization for this work; an earlier authorization does not carry over.`,
  };
}

const getOperands = (args) => args.filter((arg) => !arg.startsWith('-'));

function askToCreate(name) {
  return isAfkBranch(name) ? null
    : { decision: 'ask', reason: 'version-control.md: never create a branch without approval of its name.' };
}

function isFreelyDeletable(name, args, gitCwd) {
  if (PROTECTED_BRANCHES.has(name)) return false;
  const pushed = Boolean(runGit(['rev-parse', '--verify', '--quiet', `refs/remotes/origin/${name}`], gitCwd));
  if (TEMPORARY_BRANCH.test(name)) return !pushed;
  return STAGED_BRANCH.test(name) && !args.some((arg) => FORCE_DELETE_FLAGS.includes(arg));
}

function checkBranchCommand(args, gitCwd) {
  if (args.some((arg) => ['-d', '-D', '--delete'].includes(arg))) {
    const names = getOperands(args);
    return names.length > 0 && names.every((name) => isFreelyDeletable(name, args, gitCwd)) ? null
      : { decision: 'ask', reason: 'version-control.md: deleting a branch needs authorization. Only temporary worktree branches, and merged staged task branches with -d, are deleted without asking.' };
  }
  if (args.some((arg) => ['-m', '-M', '--move', '-c', '-C', '--copy'].includes(arg))) {
    return { decision: 'ask', reason: 'version-control.md: renaming or copying a branch needs authorization.' };
  }
  const isQuery = args.length === 0 || args.some((arg) => BRANCH_QUERY_FLAGS.has(arg.split('=')[0]));
  return isQuery ? null : askToCreate(getOperands(args)[0]);
}

// The branch named by a create flag (checkout -b <name>, switch -c <name>, switch --create=<name>).
function checkCreateFlag(args, flags) {
  const index = args.findIndex((arg) => flags.includes(arg.split('=')[0]));
  if (index === -1) return null;
  const [, inlineName] = args[index].split('=');
  return askToCreate(inlineName ?? args[index + 1]);
}

function checkMerge(args, gitCwd) {
  if (args.includes('--abort')) return null;
  const branch = runGit(['branch', '--show-current'], gitCwd);
  if (PROTECTED_BRANCHES.has(branch)) {
    return { decision: 'deny', reason: `version-control.md: never merge into ${branch}. Integration is the developer's job.` };
  }
  const target = readAfkMergeTarget();
  const sources = getOperands(args);
  const bringsTargetIn = Boolean(target) && sources.length === 1
    && [target, `origin/${target}`].includes(sources[0]);
  return isAfkBranch(branch) && bringsTargetIn ? null : {
    decision: 'ask',
    reason: 'version-control.md: merging needs authorization. The only merge allowed is the merge target into the work branch, during merge prep.',
  };
}

function checkGit(tokens, cwd) {
  const { subcommand, args, gitCwd } = readGitArguments(tokens, cwd);
  const ask = (reason) => ({ decision: 'ask', reason: `version-control.md: ${reason}` });
  switch (subcommand) {
    case 'merge':
      return checkMerge(args, gitCwd);
    case 'rebase':
      return args.includes('--abort') ? null
        : { decision: 'deny', reason: 'version-control.md: never rebase onto another branch. Integration is the developer\'s job.' };
    case 'commit':
      return checkCommit(gitCwd);
    case 'push':
    case 'pull':
    case 'reset':
      return ask(`"git ${subcommand}" needs authorization.`);
    case 'cherry-pick':
      return args.includes('--no-commit') || args.includes('-n') ? null
        : ask('only subagent worktree commits are integrated without asking, and with --no-commit.');
    case 'branch':
      return checkBranchCommand(args, gitCwd);
    case 'switch':
      return checkCreateFlag(args, ['-c', '-C', '--create', '--force-create']);
    case 'checkout':
      return checkCreateFlag(args, ['-b', '-B', '--orphan']);
    default:
      return null;
  }
}

function checkGitHub(tokens) {
  return tokens[1] === 'pr' && tokens[2] === 'merge'
    ? { decision: 'deny', reason: 'version-control.md: never merge a pull request. Integration is the developer\'s job.' }
    : null;
}

function isRecursiveSearch(tokens) {
  const command = tokens[0].toLowerCase();
  if (!SEARCH_COMMANDS.has(command)) return false;
  if (['find', 'rg', 'tree'].includes(command)) return true;
  return tokens.some((token) => /^(-[a-zA-Z]*[rR][a-zA-Z]*|--recursive|-recurse|\/s)$/i.test(token));
}

// grep and rg take the pattern as their first operand; every other operand is a path.
function getSearchPaths(tokens) {
  const operands = tokens.slice(1).filter((token) => !token.startsWith('-') && token !== '""');
  const paths = PATTERN_FIRST_COMMANDS.has(tokens[0].toLowerCase()) ? operands.slice(1) : operands;
  return paths.length > 0 ? paths : ['.'];
}

function checkSearchScope(tokens, cwd, input) {
  if (!isRecursiveSearch(tokens)) return null;
  const searchesOutside = getSearchPaths(tokens).some((token) => {
    const resolved = resolveShellPath(token, cwd);
    return !resolved || !isAllowedLocation(resolved, input);
  });
  return searchesOutside
    ? { decision: 'deny', reason: 'permissions.md: never search outside the project. Ask the developer for the location instead.' }
    : null;
}

function checkSegment(tokens, cwd, input) {
  const program = tokens[0].toLowerCase();
  if (program === 'git') return checkGit(tokens, cwd);
  if (program === 'gh') return checkGitHub(tokens);
  return checkSearchScope(tokens, cwd, input);
}

const input = readHookInput();
const command = input.tool_input?.command;
if (typeof command !== 'string') process.exit(0);

let cwd = input.cwd || process.cwd();
const results = [];
for (const tokens of splitCommandSegments(command)) {
  if (['cd', 'set-location', 'pushd'].includes(tokens[0].toLowerCase()) && tokens[1]) {
    cwd = resolveShellPath(tokens[1], cwd) || cwd;
    continue;
  }
  results.push(checkSegment(tokens, cwd, input));
}
respondWithStrictest('PreToolUse', results);
