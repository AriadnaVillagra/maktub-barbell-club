
import {
  readFile,
  readdir,
  writeFile,
  rename,
  mkdtemp,
  rm,
} from 'node:fs/promises';

import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { NO_STAGE, PRICE_TABLE_DATE, summarize } from './metrics.mjs';

const scriptDir = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(process.env.CLAUDE_PROJECT_DIR || process.cwd());

const templatePath = path.join(
  scriptDir,
  'PROJECT_TRACKER.template.html'
);

const outputPath = path.join(
  root,
  'PROJECT_TRACKER.html'
);

// Settings come from the project's .claude/settings.json env block, then process.env.
const settingsEnv = await readFile(
  path.join(root, '.claude', 'settings.json'),
  'utf8'
)
  .then((text) => JSON.parse(text).env ?? {})
  .catch(() => ({}));

function setting(name, fallback) {
  return settingsEnv[name] || process.env[name] || fallback;
}

// Resolves a configured path inside the project root.
function projectPath(name, fallback) {
  const resolved = path.resolve(root, setting(name, fallback));
  const relative = path.relative(root, resolved);

  if (relative.startsWith('..') || path.isAbsolute(relative)) {
    throw new Error(`${name} must point inside the project.`);
  }

  return { resolved, relative: relative.split(path.sep).join('/') };
}

const TEXT = {
  es: {
    unknownLang: 'TRACKER_LANG "{value}" no es válido (es, en). Se usa es.',
    missingItem: '{plan}: falta item.md.',
    unknownState: '{plan}: estado desconocido "{state}" en {id}.',
    phaseMissing: '{plan}: la fase {phase} no existe en {roadmap}.',
    nameMismatch: 'Fase {number}: el nombre no coincide entre ROADMAP.md ("{roadmapName}") y DEVELOPMENT_STATUS.md ("{statusName}").',
    invalidState: 'Fase {number}: DEVELOPMENT_STATUS.md no tiene un estado válido.',
    nextPhase: 'Fase {number} · {name}',
    noPending: 'Sin fases pendientes',
    noPhases: 'No se encontraron fases con el formato "## Fase N — Nombre" en {roadmap}. No se modificó el tracker.',
    missingMarker: 'Falta el marcador /* TRACKER_DATA */ en PROJECT_TRACKER.template.html. No se modificó el tracker.',
    updated: 'Tracker actualizado: {file}',
    roadmapRead: 'Roadmap leído: {file}',
    statusRead: 'Estado leído: {file}',
    progress: 'Progreso: {completed}/{total} fases ({percentage}%). Planes activos: {plans}.',
    warningsTitle: 'Advertencias:',
    unknownModel: 'Modelo "{model}" sin precio en la tabla: costo no disponible.',
    failed: 'No se pudo generar el tracker: {message}',
    ui: {
      progressLabel: 'Resumen de progreso',
      completedPhases: 'Fases completadas',
      progress: 'Progreso',
      nextPhase: 'Próxima fase',
      phasesHeading: 'Fases de implementación',
      subtitle: 'Development tracker · {title}',
      stages: { prep: 'Prep', design: 'Diseño', breakdown: 'En ejecución' },
      tasks: '{done}/{total} tasks',
      inReview: '{count} en revisión',
      blockedCount: '{count} bloqueadas',
      claude: 'Claude: {usage}',
      usage: '{input} entrada · {cache} caché · {output} salida',
      blockedBy: 'Bloqueado por: {ids}',
      reviewDocs: 'Revisar documentación',
      checks: 'Verificaciones',
      objective: 'Objetivo',
      dependencies: 'Dependencias',
      tasksHeading: 'Tareas',
      blockers: 'Bloqueos',
      nextSteps: 'Próximos pasos',
      criteria: 'Criterios de finalización',
      configuration: 'Configuración',
      notes: 'Notas',
      activePlans: 'Planes activos',
      plan: 'plan',
      plans: 'planes',
      noDetails: 'Todavía no hay detalles registrados en DEVELOPMENT_STATUS.md.',
      otherPlans: 'Otros planes ({count})',
      usageHeading: 'Uso de Claude por rama',
      stage: 'Etapa',
      entry: 'Entrada del plan',
      noStage: 'sin etapa',
      cost: 'Costo estimado',
      costUnavailable: 'no disponible',
      cacheRatio: 'Aciertos de caché',
      perModel: 'Por modelo',
      mainSession: 'Sesión principal',
      subagents: 'Subagentes',
      priceDate: 'Tabla de precios al {date}',
      branch: 'Rama',
      input: 'Entrada',
      cache: 'Caché',
      output: 'Salida',
      sessions: 'Sesiones',
      generated: 'Generado automáticamente · {date}',
    },
  },
  en: {
    unknownLang: 'TRACKER_LANG "{value}" is not valid (es, en). Using es.',
    missingItem: '{plan}: item.md is missing.',
    unknownState: '{plan}: unknown state "{state}" in {id}.',
    phaseMissing: '{plan}: phase {phase} does not exist in {roadmap}.',
    nameMismatch: 'Phase {number}: the name differs between ROADMAP.md ("{roadmapName}") and DEVELOPMENT_STATUS.md ("{statusName}").',
    invalidState: 'Phase {number}: DEVELOPMENT_STATUS.md has no valid state.',
    nextPhase: 'Phase {number} · {name}',
    noPending: 'No pending phases',
    noPhases: 'No phases found with the format "## Phase N — Name" in {roadmap}. The tracker was not modified.',
    missingMarker: 'The /* TRACKER_DATA */ marker is missing from PROJECT_TRACKER.template.html. The tracker was not modified.',
    updated: 'Tracker updated: {file}',
    roadmapRead: 'Roadmap read: {file}',
    statusRead: 'Status read: {file}',
    progress: 'Progress: {completed}/{total} phases ({percentage}%). Active plans: {plans}.',
    warningsTitle: 'Warnings:',
    unknownModel: 'Model "{model}" has no price in the table: cost unavailable.',
    failed: 'Could not generate the tracker: {message}',
    ui: {
      progressLabel: 'Progress summary',
      completedPhases: 'Completed phases',
      progress: 'Progress',
      nextPhase: 'Next phase',
      phasesHeading: 'Implementation phases',
      subtitle: 'Development tracker · {title}',
      stages: { prep: 'Prep', design: 'Design', breakdown: 'In execution' },
      tasks: '{done}/{total} tasks',
      inReview: '{count} in review',
      blockedCount: '{count} blocked',
      claude: 'Claude: {usage}',
      usage: '{input} input · {cache} cache · {output} output',
      blockedBy: 'Blocked by: {ids}',
      reviewDocs: 'Review documentation',
      checks: 'Checks',
      objective: 'Objective',
      dependencies: 'Dependencies',
      tasksHeading: 'Tasks',
      blockers: 'Blockers',
      nextSteps: 'Next steps',
      criteria: 'Completion criteria',
      configuration: 'Configuration',
      notes: 'Notes',
      activePlans: 'Active plans',
      plan: 'plan',
      plans: 'plans',
      noDetails: 'No details recorded in DEVELOPMENT_STATUS.md yet.',
      otherPlans: 'Other plans ({count})',
      usageHeading: 'Claude usage by branch',
      stage: 'Stage',
      entry: 'Plan entry',
      noStage: 'no stage',
      cost: 'Estimated cost',
      costUnavailable: 'unavailable',
      cacheRatio: 'Cache hit ratio',
      perModel: 'Per model',
      mainSession: 'Main session',
      subagents: 'Subagents',
      priceDate: 'Price table as of {date}',
      branch: 'Branch',
      input: 'Input',
      cache: 'Cache',
      output: 'Output',
      sessions: 'Sessions',
      generated: 'Generated automatically · {date}',
    },
  },
};

const requestedLang = setting('TRACKER_LANG', 'es');
const lang = Object.hasOwn(TEXT, requestedLang) ? requestedLang : 'es';
const text = TEXT[lang];

function format(template, values = {}) {
  return template.replace(/\{(\w+)\}/g, (_, key) => values[key]);
}

const plansPath = projectPath('ACTIVE_WORK_ROOT', '.plans');
const roadmapPath = projectPath('ROADMAP_DOC', 'docs/ROADMAP.md');
const statusPath = projectPath('DEV_STATUS_DOC', 'docs/DEVELOPMENT_STATUS.md');
const usagePath = projectPath('USAGE_LOG', '.claude/usage.local.jsonl');

const plansDir = plansPath.resolved;
const usageLogPath = usagePath.resolved;

// Files whose edits regenerate the tracker in --hook mode.
function isWatched(relative) {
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
async function readProjectDocument({ resolved }) {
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

const STATE_MAP = new Map([
  ['planned', 'Planned'],
  ['in progress', 'In Progress'],
  ['completed', 'Completed'],
  ['blocked', 'Blocked'],
]);

function normalizeState(value) {
  if (!value) return null;

  const normalized = value
    .trim()
    .replace(/^\*\*|\*\*$/g, '')
    .replace(/[.!?]+$/, '')
    .trim()
    .toLowerCase();

  return STATE_MAP.get(normalized) ?? null;
}

function splitSections(markdown, headingPattern) {
  const lines = markdown
    .replace(/\r\n/g, '\n')
    .split('\n');

  const sections = [];
  let current = null;

  for (const line of lines) {
    const match = line.match(headingPattern);

    if (match) {
      if (current) sections.push(current);

      current = {
        heading: match,
        lines: [line],
      };
    } else if (current) {
      current.lines.push(line);
    }
  }

  if (current) sections.push(current);

  return sections;
}

function extractState(text) {
  const match =
    text.match(/^\s*\*\*(?:Estado|Status):\*\*\s*(.+?)\s*$/im) ??
    text.match(/^\s*(?:Estado|Status):\s*(.+?)\s*$/im);

  return match
    ? normalizeState(match[1])
    : null;
}

function extractChecklist(text) {
  return [
    ...text.matchAll(
      /^\s*-\s*\[([ xX])\]\s*(.+?)\s*$/gm
    ),
  ].map((match) => ({
    done: match[1].toLowerCase() === 'x',
    text: match[2].trim(),
  }));
}

function extractSection(text, title) {
  const lines = text.split('\n');

  const start = lines.findIndex((line) =>
    new RegExp(
      `^###\\s+${title}\\s*$`,
      'i'
    ).test(line.trim())
  );

  if (start < 0) return '';

  const result = [];

  for (let i = start + 1; i < lines.length; i++) {
    if (/^#{1,3}\s/.test(lines[i])) break;

    result.push(lines[i]);
  }

  return result.join('\n').trim();
}

function parseRoadmap(markdown) {
  const sections = splitSections(
    markdown,
    /^##\s+(?:Fase|Phase)\s+(\d+)\s*[—-]\s*(.+?)\s*$/i
  );

  return sections
    .map(({ heading, lines }) => {
      const body = lines.join('\n');

      return {
        number: Number(heading[1]),
        name: heading[2].trim(),
        roadmapState: extractState(body),

        objective:
          (
            body.match(
              /^\*\*Objetivo:\*\*\s*(.+)$/im
            ) ?? []
          )[1]?.trim() ?? '',

        dependencies: extractSection(
          body,
          'Dependencias'
        ),

        criteria: extractSection(
          body,
          'Criterios de finalización'
        ),
      };
    })
    .sort((a, b) => a.number - b.number);
}

function parseDevelopmentStatus(markdown) {
  const sections = splitSections(
    markdown,
    /^##\s+(?:Fase|Phase)\s+(\d+)\s*[—-]\s*(.+?)\s*$/i
  );

  return new Map(
    sections.map(({ heading, lines }) => {
      const body = lines.join('\n');

      return [
        Number(heading[1]),
        {
          name: heading[2].trim(),
          state: extractState(body),
          checks: extractChecklist(body),

          configuration: extractSection(
            body,
            'Configuración'
          ),

          notes: extractSection(body, 'Nota'),
          tasks: extractSection(body, 'Tareas'),
          blockers: extractSection(body, 'Bloqueos'),

          nextSteps: extractSection(
            body,
            'Próximos pasos'
          ),
        },
      ];
    })
  );
}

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

async function readPlans(warnings) {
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

async function readUsageRecords() {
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

function groupRows(records, keyOf, labelOf) {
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
function planOfRecord(record, plans) {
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
function usageForPlan(records) {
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

function markdownToText(value = '') {
  return value
    .replace(/^\s*[-*]\s+/gm, '• ')
    .replace(/\*\*(.*?)\*\*/g, '$1')
    .replace(/`([^`]+)`/g, '$1')
    .trim();
}

function buildModel(roadmap, development, plans, planWarnings, usageRecords) {
  const warnings = [...planWarnings];
  const recordsByPlan = new Map(plans.map((plan) => [plan, []]));

  for (const record of usageRecords) {
    recordsByPlan.get(planOfRecord(record, plans))?.push(record);
  }

  for (const plan of plans) {
    plan.usage = usageForPlan(recordsByPlan.get(plan));
  }

  for (const [model, entry] of Object.entries(summarize(usageRecords).byModel)) {
    if (entry.cost === null) warnings.push(format(text.unknownModel, { model }));
  }
  const phaseNumbers = new Set(roadmap.map((phase) => phase.number));

  for (const plan of plans) {
    if (plan.phase && !phaseNumbers.has(plan.phase)) {
      warnings.push(
        format(text.phaseMissing, {
          plan: `${plansPath.relative}/${plan.name}`,
          phase: plan.phase,
          roadmap: roadmapPath.relative,
        })
      );
    }
  }

  const phases = roadmap.map((phase) => {
    const detail = development.get(phase.number);

    if (
      detail?.name &&
      detail.name.toLowerCase() !==
        phase.name.toLowerCase()
    ) {
      warnings.push(
        format(text.nameMismatch, {
          number: phase.number,
          roadmapName: phase.name,
          statusName: detail.name,
        })
      );
    }

    // DEVELOPMENT_STATUS.md is the only source of phase state.
    if (detail && !detail.state) {
      warnings.push(format(text.invalidState, { number: phase.number }));
    }

    const state = detail?.state ?? 'Planned';

    return {
      number: phase.number,
      name: phase.name,
      state,
      objective: phase.objective,

      dependencies: markdownToText(
        phase.dependencies
      ),

      criteria: markdownToText(
        phase.criteria
      ),

      checks: detail?.checks ?? [],

      configuration: markdownToText(
        detail?.configuration
      ),

      notes: markdownToText(detail?.notes),
      tasks: markdownToText(detail?.tasks),
      blockers: markdownToText(detail?.blockers),

      nextSteps: markdownToText(
        detail?.nextSteps
      ),

      hasDevelopmentDetails: Boolean(detail),

      plans: plans.filter((plan) => plan.phase === phase.number),
    };
  });

  const otherPlans = plans.filter(
    (plan) => !plan.phase || !phaseNumbers.has(plan.phase)
  );

  const completed = phases.filter(
    (phase) => phase.state === 'Completed'
  ).length;

  const inProgress = phases.filter(
    (phase) => phase.state === 'In Progress'
  ).length;

  const blocked = phases.filter(
    (phase) => phase.state === 'Blocked'
  ).length;

  const next =
    phases.find(
      (phase) => phase.state === 'In Progress'
    ) ??
    phases.find(
      (phase) =>
        phase.state === 'Planned' ||
        phase.state === 'Blocked'
    );

  return {
    generatedAt: new Date().toISOString(),
    lang,
    ui: text.ui,

    title: 'MVP 1 — Project Creation',

    total: phases.length,
    completed,
    inProgress,
    blocked,

    percentage: phases.length
      ? Math.round(
          (completed / phases.length) * 100
        )
      : 0,

    nextPhase: next
      ? format(text.nextPhase, { number: next.number, name: next.name })
      : text.noPending,

    phases,
    otherPlans,
    activePlans: plans.length,
    priceDate: PRICE_TABLE_DATE,
    usage: groupRows(
      usageRecords,
      (record) => record.branch || 'unknown',
      (branch) => ({ branch })
    ),
    warnings,
  };
}

// In --hook mode, stdin carries the Claude Code PostToolUse payload.
async function hookTouchesTracker() {
  let input = '';

  for await (const chunk of process.stdin) input += chunk;

  let filePath = '';

  try {
    filePath = JSON.parse(input)?.tool_input?.file_path ?? '';
  } catch {
    return false;
  }

  const relative = path
    .relative(root, path.resolve(root, filePath))
    .split(path.sep)
    .join('/');

  return isWatched(relative);
}

async function main() {
  const hookMode = process.argv.includes('--hook');

  if (hookMode && !(await hookTouchesTracker())) return;

  const planWarnings = [];

  if (lang !== requestedLang) {
    planWarnings.push(format(text.unknownLang, { value: requestedLang }));
  }

  const [
    roadmapFile,
    statusFile,
    template,
    plans,
    usageRecords,
  ] = await Promise.all([
    readProjectDocument(roadmapPath),
    readProjectDocument(statusPath),
    readFile(templatePath, 'utf8'),
    readPlans(planWarnings),
    readUsageRecords(),
  ]);

  const roadmap = roadmapFile
    ? parseRoadmap(roadmapFile.content)
    : [];

  const development = statusFile
    ? parseDevelopmentStatus(statusFile.content)
    : new Map();

  const model = buildModel(
    roadmap,
    development,
    plans,
    planWarnings,
    usageRecords
  );

  if (roadmapFile && model.total === 0) {
    throw new Error(format(text.noPhases, { roadmap: roadmapPath.relative }));
  }

  if (!template.includes('/* TRACKER_DATA */')) {
    throw new Error(text.missingMarker);
  }

  const payload = JSON.stringify(model).replace(
    /</g,
    '\\u003c'
  );

  const html = template
    .replace(/\{\{(\w+)\}\}/g, (_, key) =>
      key === 'lang' ? lang : text.ui[key]
    )
    .replace('/* TRACKER_DATA */', () => `window.TRACKER_DATA = ${payload};`);

  const tempDir = await mkdtemp(
    path.join(root, '.tracker-tmp-')
  );

  const tempPath = path.join(
    tempDir,
    'PROJECT_TRACKER.html'
  );

  try {
    await writeFile(tempPath, html, 'utf8');

    await rename(tempPath, outputPath);
  } finally {
    await rm(tempDir, {
      recursive: true,
      force: true,
    });
  }

  if (hookMode) return;

  console.log(
    format(text.updated, { file: path.relative(root, outputPath) })
  );

  if (roadmapFile) {
    console.log(
      format(text.roadmapRead, {
        file: path.relative(root, roadmapFile.filePath),
      })
    );
  }

  if (statusFile) {
    console.log(
      format(text.statusRead, {
        file: path.relative(root, statusFile.filePath),
      })
    );
  }

  console.log(
    format(text.progress, {
      completed: model.completed,
      total: model.total,
      percentage: model.percentage,
      plans: model.activePlans,
    })
  );

  if (model.warnings.length) {
    console.warn(`\n${text.warningsTitle}`);

    for (const warning of model.warnings) {
      console.warn(`- ${warning}`);
    }
  }
}

main().catch((error) => {
  console.error(format(text.failed, { message: error.message }));

  process.exitCode = 1;
});
