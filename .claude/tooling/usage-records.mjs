import { readFile } from 'node:fs/promises';
import { NO_STAGE, summarize } from './metrics.mjs';
import { text, usageLogPath } from './tracker-config.mjs';

export async function readUsageRecords() {
  let content = '';

  try {
    content = await readFile(usageLogPath, 'utf8');
  } catch (error) {
    if (error.code === 'ENOENT') return [];
    throw error;
  }

  const records = [];

  for (const line of content.split('\n')) {
    try {
      const record = JSON.parse(line);
      if (record && typeof record === 'object') records.push(record);
    } catch {
      continue;
    }
  }

  return records;
}

// Flat usage row for the page. cost is null when a model has no price (unavailable).
function usageRow(records, label) {
  const summary = summarize(records);
  const { input, cacheWrite, cacheRead, output, total } = summary.tokens;

  return {
    ...label,
    input,
    cacheWrite,
    cacheRead,
    output,
    total,
    cost: summary.cost,
    cacheHitRatio: summary.cacheHitRatio,
    models: Object.entries(summary.byModel)
      .map(([model, entry]) => ({ model, total: entry.tokens.total, cost: entry.cost }))
      .sort((a, b) => b.total - a.total),
    main: { total: summary.main.tokens.total, cost: summary.main.cost },
    subagent: { total: summary.subagent.tokens.total, cost: summary.subagent.cost },
    messages: records.length,
    sessions: new Set(records.map((record) => record.session)).size,
  };
}

export function groupRows(records, keyOf, labelOf) {
  const groups = new Map();

  for (const record of records) {
    const key = keyOf(record);
    if (!groups.has(key)) groups.set(key, []);
    groups.get(key).push(record);
  }

  return [...groups]
    .map(([key, list]) => usageRow(list, labelOf(key)))
    .sort((a, b) => b.total - a.total);
}

const stageKey = (record) => (record.item && record.stage) || NO_STAGE;
const entryKey = (record) =>
  record.item ? `${record.item} / ${record.entry || '-'}` : NO_STAGE;

// A plan's records match by item when present, otherwise by branch (the plan's
// name, optionally behind a prefix such as feat/<plan>).
export function planOfRecord(record, plans) {
  const matches = (plan, value) => value && (value === plan.dir || value === plan.name);

  return (
    plans.find((plan) => matches(plan, record.item)) ??
    plans.find(
      (plan) =>
        matches(plan, record.branch) ||
        matches(plan, String(record.branch ?? '').split('/').pop())
    ) ??
    null
  );
}

// Page data per plan: usage row plus stages[] and entries[] rows ("no stage" for
// records without attribution), each row {label, ...usageRow}.
export function usageForPlan(records) {
  if (!records.length) return null;

  return {
    ...usageRow(records, {}),
    stages: groupRows(records, stageKey, (key) => ({
      stage: key,
      label: key === NO_STAGE ? text.ui.noStage : key,
    })),
    entries: groupRows(records, entryKey, (key) => ({
      entry: key,
      label: key === NO_STAGE ? text.ui.noStage : key,
    })),
  };
}
