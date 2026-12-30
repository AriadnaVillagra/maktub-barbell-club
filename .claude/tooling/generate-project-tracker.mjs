import { readFile, writeFile, rename, mkdtemp, rm } from 'node:fs/promises';
import path from 'node:path';
import { PRICE_TABLE_DATE, summarize } from './metrics.mjs';
import {
  format,
  isWatched,
  lang,
  plansPath,
  readProjectDocument,
  requestedLang,
  roadmapPath,
  root,
  scriptDir,
  statusPath,
  text,
} from './tracker-config.mjs';
import { parseDevelopmentStatus, parseRoadmap } from './roadmap-parser.mjs';
import { readPlans } from './plans-reader.mjs';
import { groupRows, planOfRecord, readUsageRecords, usageForPlan } from './usage-records.mjs';

const templatePath = path.join(scriptDir, 'PROJECT_TRACKER.template.html');
const outputPath = path.join(root, 'PROJECT_TRACKER.html');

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
      stage: phase.stage,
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

    title: (next ?? phases.at(-1))?.stage ?? '',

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
