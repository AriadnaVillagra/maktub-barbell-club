// Parsers for ROADMAP.md (phases grouped by stage) and DEVELOPMENT_STATUS.md.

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

const STAGE_HEADING = /^#\s+(?:Etapa|Stage)\s+(\d+)\s*[—-]\s*(.+?)\s*$/i;
const PHASE_HEADING = /^##\s+(?:Fase|Phase)\s+(\d+)\s*[—-]\s*(.+?)\s*$/i;

// A section ends at the next "#" or "##" heading. Other "#" headings end the current stage.
function splitSections(markdown, headingPattern) {
  const sections = [];
  let current = null;
  let stage = null;

  for (const line of markdown.replace(/\r\n/g, '\n').split('\n')) {
    const match = line.match(headingPattern);

    if (match) {
      if (current) sections.push(current);
      current = { heading: match, stage, lines: [line] };
      continue;
    }

    if (/^#{1,2}\s/.test(line)) {
      if (current) sections.push(current);
      current = null;

      if (line.startsWith('# ')) {
        const stageMatch = line.match(STAGE_HEADING);
        stage = stageMatch ? stageMatch[2].trim() : null;
      }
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

export function parseRoadmap(markdown) {
  const sections = splitSections(markdown, PHASE_HEADING);

  return sections
    .map(({ heading, stage, lines }) => {
      const body = lines.join('\n');

      return {
        stage,
        number: Number(heading[1]),
        name: heading[2].trim(),
        roadmapState: extractState(body),

        objective:
          (
            body.match(
              /^\*\*(?:Objetivo|Objective):\*\*\s*(.+)$/im
            ) ?? []
          )[1]?.trim() ?? '',

        dependencies: extractSection(
          body,
          '(?:Dependencias|Dependencies)'
        ),

        criteria: extractSection(
          body,
          '(?:Criterios de finalización|Completion criteria)'
        ),
      };
    })
    .sort((a, b) => a.number - b.number);
}

export function parseDevelopmentStatus(markdown) {
  const sections = splitSections(markdown, PHASE_HEADING);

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
