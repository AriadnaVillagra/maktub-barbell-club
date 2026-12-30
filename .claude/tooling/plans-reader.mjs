import { readdir, readFile } from 'node:fs/promises';
import path from 'node:path';
import { format, plansDir, plansPath, text } from './tracker-config.mjs';

const PLAN_STATES = new Set([
  'stub',
  'refined',
  'in-progress',
  'blocked',
  'review',
  'done',
]);

function parseFrontmatter(markdown) {
  const match = markdown.match(/^---\n([\s\S]*?)\n---/);
  const fields = {};

  if (!match) return fields;

  for (const line of match[1].split('\n')) {
    const field = line.match(/^(\w+):\s*(.*?)\s*$/);
    if (field) fields[field[1]] = field[2];
  }

  return fields;
}

function parseProgress(markdown) {
  const rows = [];

  for (const line of markdown.split('\n')) {
    const cells = line
      .trim()
      .replace(/^\||\|$/g, '')
      .split('|')
      .map((cell) => cell.trim());

    const id = cells[0] ?? '';
    const level = id.match(/^(story|task|issue)-\d/)?.[1];

    if (!level || cells.length < 3) continue;

    rows.push({
      id,
      level,
      title: cells[1],
      state: cells[2].toLowerCase(),
      blockedBy: cells[3] ?? '',
      commit: (cells[4] ?? '').replace(/`/g, ''),
    });
  }

  return rows;
}

export async function readPlans(warnings) {
  let entries;

  try {
    entries = await readdir(plansDir, { withFileTypes: true });
  } catch (error) {
    if (error.code === 'ENOENT') return [];
    throw error;
  }

  const plans = [];

  for (const entry of entries) {
    if (!entry.isDirectory() || entry.name === 'archive') continue;

    const dir = path.join(plansDir, entry.name);
    const read = (file) =>
      readFile(path.join(dir, file), 'utf8').catch((error) => {
        if (error.code === 'ENOENT') return null;
        throw error;
      });

    const [item, design, progress] = await Promise.all([
      read('item.md'),
      read('design.md'),
      read('progress.md'),
    ]);

    const meta = item ? parseFrontmatter(item) : {};
    const entriesList = progress ? parseProgress(progress) : [];

    if (!item) {
      warnings.push(
        format(text.missingItem, { plan: `${plansPath.relative}/${entry.name}` })
      );
    }

    for (const row of entriesList) {
      if (!PLAN_STATES.has(row.state)) {
        warnings.push(
          format(text.unknownState, {
            plan: `${plansPath.relative}/${entry.name}`,
            state: row.state,
            id: row.id,
          })
        );
      }
    }

    const leaves = entriesList.filter((row) => row.level === 'task');
    const units = leaves.length ? leaves : entriesList;

    plans.push({
      dir: entry.name,
      name: meta.name || entry.name,
      phase: Number(meta.phase) || null,
      magnitude: meta.magnitude ?? '',
      stage: progress ? 'breakdown' : design ? 'design' : 'prep',
      entries: entriesList,
      done: units.filter((row) => row.state === 'done').length,
      total: units.length,
      blocked: entriesList.filter((row) => row.state === 'blocked').length,
      review: entriesList.filter((row) => row.state === 'review').length,
    });
  }

  return plans.sort((a, b) => a.name.localeCompare(b.name));
}
