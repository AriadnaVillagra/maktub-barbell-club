import { readFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { TEXT } from './tracker-text.mjs';

export const scriptDir = path.dirname(fileURLToPath(import.meta.url));
export const root = path.resolve(process.env.CLAUDE_PROJECT_DIR || process.cwd());

// Settings come from the project's .claude/settings.json env block, then process.env.
const settingsEnv = await readFile(
  path.join(root, '.claude', 'settings.json'),
  'utf8'
)
  .then((text) => JSON.parse(text).env ?? {})
  .catch(() => ({}));

export function setting(name, fallback) {
  return settingsEnv[name] || process.env[name] || fallback;
}

// Resolves a configured path inside the project root.
export function projectPath(name, fallback) {
  const resolved = path.resolve(root, setting(name, fallback));
  const relative = path.relative(root, resolved);

  if (relative.startsWith('..') || path.isAbsolute(relative)) {
    throw new Error(`${name} must point inside the project.`);
  }

  return { resolved, relative: relative.split(path.sep).join('/') };
}

export const requestedLang = setting('TRACKER_LANG', 'es');
export const lang = Object.hasOwn(TEXT, requestedLang) ? requestedLang : 'es';
export const text = TEXT[lang];

export function format(template, values = {}) {
  return template.replace(/\{(\w+)\}/g, (_, key) => values[key]);
}

export const plansPath = projectPath('ACTIVE_WORK_ROOT', '.plans');
export const roadmapPath = projectPath('ROADMAP_DOC', 'docs/ROADMAP.md');
export const statusPath = projectPath('DEV_STATUS_DOC', 'docs/DEVELOPMENT_STATUS.md');
export const usagePath = projectPath('USAGE_LOG', '.claude/usage.local.jsonl');

export const plansDir = plansPath.resolved;
export const usageLogPath = usagePath.resolved;

// Files whose edits regenerate the tracker in --hook mode.
export function isWatched(relative) {
  return (
    relative === roadmapPath.relative ||
    relative === statusPath.relative ||
    (relative.startsWith(`${plansPath.relative}/`) &&
      /^[^/]+\/(item|progress)\.md$/.test(
        relative.slice(plansPath.relative.length + 1)
      ))
  );
}

// A missing document is not an error: the tracker then shows plans only.
export async function readProjectDocument({ resolved }) {
  try {
    return {
      content: await readFile(resolved, 'utf8'),
      filePath: resolved,
    };
  } catch (error) {
    if (error.code === 'ENOENT') return null;
    throw error;
  }
}
