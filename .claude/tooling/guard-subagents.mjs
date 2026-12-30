#!/usr/bin/env node
// Agent tool hook. PreToolUse: denies briefs that do not forbid searching outside the repository.
// PostToolUse: adds the rules for integrating and cleaning up after the subagent.

import { readHookContext, readHookInput, respond } from './hook-io.mjs';

const AGENTS_WITHOUT_FILE_ACCESS = new Set(['web-fetch']);
const OUTSIDE_SEARCH_BAN_PATTERN = /outside (of )?(the|this) (repo|repository|project)/i;

const input = readHookInput();
const toolInput = input.tool_input || {};

if (input.hook_event_name === 'PostToolUse') {
  respond('PostToolUse', { context: readHookContext('subagent-integration.md') });
}

const needsSearchBan = !AGENTS_WITHOUT_FILE_ACCESS.has(toolInput.subagent_type);
if (needsSearchBan && !OUTSIDE_SEARCH_BAN_PATTERN.test(toolInput.prompt || '')) {
  respond('PreToolUse', {
    decision: 'deny',
    reason: 'subagents.md: every brief explicitly forbids searching outside the repository. Add that line and launch again.',
  });
}
