#!/usr/bin/env node
// Claude Code status line: folder, branch, model, effort, context, plan rate limits and cost.
// Reads the status line JSON from stdin; prints one line. Costs no model tokens.

import { execFileSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { basename, join } from 'node:path';

const RESET = '\x1b[0m';
const DIM = '\x1b[2m';
const COLORS = { green: '\x1b[32m', yellow: '\x1b[33m', red: '\x1b[31m' };

const colorFor = (pct, warn, danger) =>
  pct >= danger ? COLORS.red : pct >= warn ? COLORS.yellow : COLORS.green;

const paint = (color, text) => `${color}${text}${RESET}`;

const rgb = (r, g, b) => `\x1b[38;2;${r};${g};${b}m`;
const GOLD = rgb(183, 153, 0);
const TEAL = rgb(0, 168, 154);
// Temperature scale: the stronger the model or the higher the effort, the hotter the color.
const TEMPERATURE = [rgb(60, 140, 255), rgb(0, 175, 175), rgb(215, 170, 0), rgb(235, 120, 0), rgb(220, 40, 40)];
const MODEL_TEMPERATURE = { haiku: 0, sonnet: 1, opus: 3, fable: 4 };
const EFFORT_TEMPERATURE = { low: 0, medium: 1, high: 2, xhigh: 3, max: 4 };

function temperatureColor(scale, value) {
  const key = Object.keys(scale).find((name) => value.toLowerCase().includes(name));
  return key === undefined ? DIM : TEMPERATURE[scale[key]];
}

function gitBranch(cwd) {
  try {
    return execFileSync('git', ['-C', cwd, '--no-optional-locks', 'rev-parse', '--abbrev-ref', 'HEAD'], {
      encoding: 'utf8',
      stdio: ['ignore', 'pipe', 'ignore'],
    }).trim();
  } catch {
    return '';
  }
}

function locationPart(input) {
  const cwd = input.workspace?.current_dir ?? input.cwd;
  if (!cwd) return null;
  const branch = gitBranch(cwd);
  return paint(GOLD, basename(cwd)) + (branch ? ` ${paint(TEAL, branch)}` : '');
}

function modelPart(model) {
  const name = (model?.display_name ?? 'Claude').replace(/ \([^)]*\)$/, '');
  return paint(temperatureColor(MODEL_TEMPERATURE, name), name);
}

// The payload reports ultracode and auto as their resolved level; the session's last /effort
// command in the global history tells them apart.
function effortSelection(sessionId) {
  if (!sessionId) return '';
  try {
    const configDir = process.env.CLAUDE_CONFIG_DIR ?? join(homedir(), '.claude');
    const history = readFileSync(join(configDir, 'history.jsonl'), 'utf8');
    const lines = history.split('\n').filter((line) => line.includes(`"sessionId":"${sessionId}"`));
    for (const line of lines.reverse()) {
      const match = line.match(/"display":"\/effort ([A-Za-z]+)"/);
      if (match) return match[1];
    }
  } catch {}
  return '';
}

function effortPart(input) {
  const level = input.effort?.level;
  if (!level) return null;
  const selection = effortSelection(input.session_id);
  const label = selection === 'ultracode' || selection === 'auto' ? `${selection}(${level})` : level;
  return paint(temperatureColor(EFFORT_TEMPERATURE, level), label);
}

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
    locationPart(input),
    modelPart(input.model),
    effortPart(input),
    contextPart(input.context_window),
    limitPart('5h', input.rate_limits?.five_hour),
    limitPart('7d', input.rate_limits?.seven_day),
  ];

  const cost = input.cost?.total_cost_usd;
  if (cost != null) parts.push(`${DIM}~$${cost.toFixed(2)}${RESET}`);

  return parts.filter(Boolean).join(' · ');
}

let raw = '';
for await (const chunk of process.stdin) raw += chunk;

try {
  process.stdout.write(render(JSON.parse(raw)));
} catch {
  process.stdout.write('Claude');
}
