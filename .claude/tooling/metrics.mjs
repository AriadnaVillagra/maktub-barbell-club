// Pure usage metrics over log records: tokens, estimated cost, cache hit ratio,
// per-model and main/subagent breakdowns, grouped by branch, item, stage and entry.

import { PRICE_TABLE } from './price-table.mjs';

export const NO_STAGE = 'no stage';
export const PRICE_TABLE_DATE = PRICE_TABLE.date;

const FIELDS = ['input', 'cacheWrite', 'cacheRead', 'output'];
const emptyTokens = () => ({ input: 0, cacheWrite: 0, cacheRead: 0, output: 0, total: 0 });

function addTokens(tokens, record) {
  for (const field of FIELDS) {
    const value = Number(record[field]) || 0;
    tokens[field] += value;
    tokens.total += value;
  }
}

export function cacheHitRatio(tokens) {
  const denominator = tokens.input + tokens.cacheWrite + tokens.cacheRead;
  return denominator > 0 ? tokens.cacheRead / denominator : null;
}

// Null when the model has no price, so a missing rate never reads as zero cost.
function modelCost(model, tokens, prices) {
  const rates = prices.models[model];
  if (!rates) return null;
  return FIELDS.reduce((sum, field) => sum + (tokens[field] * rates[field]) / 1e6, 0);
}

function sumCosts(parts) {
  return parts.some((cost) => cost === null) ? null : parts.reduce((sum, cost) => sum + cost, 0);
}

function bucket(records, prices) {
  const tokens = emptyTokens();
  const byModel = {};
  for (const record of records) {
    addTokens(tokens, record);
    const model = record.model || 'unknown';
    byModel[model] ??= { tokens: emptyTokens() };
    addTokens(byModel[model].tokens, record);
  }
  for (const [model, entry] of Object.entries(byModel)) {
    entry.cost = modelCost(model, entry.tokens, prices);
  }
  return { tokens, byModel, cost: sumCosts(Object.values(byModel).map((entry) => entry.cost)) };
}

export function summarize(records, prices = PRICE_TABLE) {
  const all = bucket(records, prices);
  const main = bucket(records.filter((record) => !record.subagent), prices);
  const subagent = bucket(records.filter((record) => record.subagent), prices);
  const warnings = Object.entries(all.byModel)
    .filter(([, entry]) => entry.cost === null)
    .map(([model]) => `No price for model "${model}": cost unavailable`);
  return {
    tokens: all.tokens,
    cost: all.cost,
    cacheHitRatio: cacheHitRatio(all.tokens),
    byModel: all.byModel,
    main: { tokens: main.tokens, cost: main.cost },
    subagent: { tokens: subagent.tokens, cost: subagent.cost },
    warnings,
  };
}

function groupBy(records, keyOf, prices) {
  const groups = new Map();
  for (const record of records) {
    const key = keyOf(record);
    if (!groups.has(key)) groups.set(key, []);
    groups.get(key).push(record);
  }
  return Object.fromEntries([...groups].map(([key, list]) => [key, summarize(list, prices)]));
}

const itemOf = (record) => record.item || NO_STAGE;
const stageOf = (record) => (record.item && record.stage) || NO_STAGE;
const entryOf = (record) => (record.item ? `${record.item} / ${record.entry || 'no entry'}` : NO_STAGE);

export function computeMetrics(records, prices = PRICE_TABLE) {
  const summary = summarize(records, prices);
  return {
    priceDate: prices.date,
    total: summary,
    byBranch: groupBy(records, (record) => record.branch || 'unknown', prices),
    byItem: groupBy(records, itemOf, prices),
    byStage: groupBy(records, stageOf, prices),
    byEntry: groupBy(records, entryOf, prices),
    warnings: summary.warnings,
  };
}
