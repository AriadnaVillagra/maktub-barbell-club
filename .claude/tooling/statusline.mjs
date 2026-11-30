#!/usr/bin/env node
// Claude Code status line: model, context usage, plan rate limits and session cost.
// Reads the status line JSON from stdin; prints one line. Costs no model tokens.

const RESET = '\x1b[0m';
const DIM = '\x1b[2m';
const COLORS = { green: '\x1b[32m', yellow: '\x1b[33m', red: '\x1b[31m' };

const colorFor = (pct, warn, danger) =>
  pct >= danger ? COLORS.red : pct >= warn ? COLORS.yellow : COLORS.green;

const paint = (color, text) => `${color}${text}${RESET}`;

function bar(pct, width = 10) {
  const filled = Math.round((Math.min(pct, 100) / 100) * width);
  return '█'.repeat(filled) + '░'.repeat(width - filled);
}

function formatTokens(value) {
  if (value >= 1e6) return `${(value / 1e6).toFixed(1)}M`;
  if (value >= 1e3) return `${Math.round(value / 1e3)}k`;
  return String(value);
}

function formatReset(epochSeconds) {
  if (!epochSeconds) return '';
  const minutes = Math.max(0, Math.round((epochSeconds * 1000 - Date.now()) / 60000));
  if (minutes >= 1440) return `${Math.round(minutes / 1440)}d`;
  if (minutes >= 60) return `${Math.floor(minutes / 60)}h${String(minutes % 60).padStart(2, '0')}`;
  return `${minutes}m`;
}

function contextPart(context) {
  const pct = context?.used_percentage;
  if (pct == null) return `${DIM}ctx —${RESET}`;
  const rounded = Math.round(pct);
  const color = colorFor(rounded, 50, 75);
  const used = context.context_window_size
    ? ` ${formatTokens(Math.round((pct / 100) * context.context_window_size))}/${formatTokens(context.context_window_size)}`
    : '';
  const hint = rounded >= 75 ? ' /clear o /compact' : rounded >= 50 ? ' /compact pronto' : '';
  return paint(color, `ctx ${bar(rounded)} ${rounded}%${used}${hint}`);
}

function limitPart(label, window) {
  const pct = window?.used_percentage;
  if (pct == null) return null;
  const rounded = Math.round(pct);
  const reset = formatReset(window.resets_at);
  return paint(colorFor(rounded, 60, 85), `${label} ${rounded}%`) + (reset ? `${DIM}↻${reset}${RESET}` : '');
}

function render(input) {
  const parts = [
    input.model?.display_name ?? 'Claude',
    contextPart(input.context_window),
    limitPart('5h', input.rate_limits?.five_hour),
    limitPart('7d', input.rate_limits?.seven_day),
  ];

  const cost = input.cost?.total_cost_usd;
  if (cost != null) parts.push(`${DIM}~$${cost.toFixed(2)}${RESET}`);
  if (input.effort?.level) parts.push(`${DIM}effort ${input.effort.level}${RESET}`);

  return parts.filter(Boolean).join(' · ');
}

let raw = '';
for await (const chunk of process.stdin) raw += chunk;

try {
  process.stdout.write(render(JSON.parse(raw)));
} catch {
  process.stdout.write('Claude');
}
