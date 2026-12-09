#!/usr/bin/env node
import { readFile, writeFile, mkdir, rename } from 'node:fs/promises';
import { realpathSync } from 'node:fs';
import path from 'node:path';
import { assertNoSymlinkPath, resolveWorkspacePath } from '../scripts/safe-workspace-path.mjs';

const ROOT = realpathSync(process.cwd());
const STATE_DIR = path.join(ROOT, '.cursor', 'runtime');
const STATE_PATH = path.join(STATE_DIR, 'active-plan.json');
const MAX_FOLLOWUPS = 5;

function output(value = {}) {
  process.stdout.write(`${JSON.stringify(value)}\n`);
}

async function readStdin() {
  let input = '';
  for await (const chunk of process.stdin) input += chunk;
  return input;
}

async function saveState(state) {
  assertNoSymlinkPath(ROOT, STATE_DIR, 'Execution state directory');
  await mkdir(STATE_DIR, { recursive: true });
  assertNoSymlinkPath(ROOT, STATE_PATH, 'Execution state');
  const temporary = `${STATE_PATH}.tmp`;
  assertNoSymlinkPath(ROOT, temporary, 'Execution state temporary file');
  state.updatedAt = new Date().toISOString();
  await writeFile(temporary, `${JSON.stringify(state, null, 2)}\n`, 'utf8');
  await rename(temporary, STATE_PATH);
}

function setPlanStatus(content, status, reason = '') {
  const suffix = reason ? ` — ${reason.replaceAll('|', '/').replaceAll('\n', ' ')}` : '';
  const line = `**Workflow status:** ${status}${suffix}`;
  return /^\*\*Workflow status:\*\*.*$/m.test(content)
    ? content.replace(/^\*\*Workflow status:\*\*.*$/m, line)
    : `${line}\n\n${content}`;
}

function listPendingTodos(content) {
  const heading = '## Agent Execution TODO';
  const start = content.indexOf(heading);
  if (start < 0) return ['Missing required Agent Execution TODO section'];
  const bodyStart = start + heading.length;
  const after = content.slice(bodyStart);
  const nextHeading = after.search(/^##\s/m);
  const section = nextHeading < 0 ? after : after.slice(0, nextHeading);
  const pending = [];
  const found = new Set();
  for (const match of section.matchAll(/^\s*-\s+\[([ xX])\]\s+\[(T\d{2})\]\s+(.+)$/gm)) {
    found.add(match[2]);
    if (match[1].toLowerCase() !== 'x') pending.push(`[${match[2]}] ${match[3].trim()}`);
  }
  for (let i = 1; i <= 12; i += 1) {
    const id = `T${String(i).padStart(2, '0')}`;
    if (!found.has(id)) pending.push(`[${id}] Missing required checklist item`);
  }
  return pending;
}

async function main() {
  let payload;
  try { payload = JSON.parse(await readStdin()); } catch { output(); return; }
  if (payload.status !== 'completed') { output(); return; }

  let state;
  try {
    assertNoSymlinkPath(ROOT, STATE_PATH, 'Execution state');
    state = JSON.parse(await readFile(STATE_PATH, 'utf8'));
  } catch { output(); return; }
  if (state.status !== 'active') { output(); return; }
  if (state.conversationId && payload.conversation_id && state.conversationId !== payload.conversation_id) { output(); return; }
  if (!state.conversationId && payload.conversation_id) {
    state.conversationId = payload.conversation_id;
    await saveState(state);
  }

  let planPath;
  try {
    planPath = resolveWorkspacePath(ROOT, state.planPath, 'Active plan').resolved;
  } catch {
    state.status = 'blocked';
    state.blockReason = 'Active plan path escaped the workspace root.';
    await saveState(state);
    output();
    return;
  }

  let content;
  try {
    assertNoSymlinkPath(ROOT, planPath, 'Active plan');
    content = await readFile(planPath, 'utf8');
  } catch {
    state.status = 'blocked';
    state.blockReason = `Active plan file is missing: ${state.planPath}`;
    await saveState(state);
    output();
    return;
  }

  const pending = listPendingTodos(content);
  const loopCount = Number.isInteger(payload.loop_count) ? payload.loop_count : 0;
  if (loopCount >= MAX_FOLLOWUPS) {
    state.status = 'blocked';
    const pendingSummary = pending.length ? pending.join('; ') : 'All TODOs are checked but the plan completion gate was not run.';
    state.blockReason = `Stop-hook continuation limit reached (${MAX_FOLLOWUPS}). ${pendingSummary}`;
    await saveState(state);
    await writeFile(planPath, setPlanStatus(content, 'BLOCKED', state.blockReason), 'utf8');
    output();
    return;
  }

  if (pending.length === 0) {
    output({ followup_message: `The Agent Execution TODO in ${state.planPath} is fully checked, but the plan is still active. Verify the evidence section and latest cycle result, then run: node .cursor/scripts/plan-state.mjs complete. Do not claim completion unless the command succeeds.` });
    return;
  }

  state.hookFollowups = loopCount + 1;
  await saveState(state);
  output({
    followup_message: [
      `Execution plan is still active: ${state.planPath}.`,
      `Review/fix/test cycles used: ${state.cycleCount}/3. Do not exceed three cycles.`,
      'Continue from the first unchecked item in the plan. Do not restart completed work.',
      'Update the plan checkbox immediately after each item is actually completed by running `node .cursor/scripts/plan-state.mjs tick --id <Txx>`.',
      'Record every review/fix/test cycle with `cycle-start` and `cycle-finish`. Stop and mark BLOCKED if no progress is possible or the cycle limit is reached.',
      `Remaining items: ${pending.slice(0, 8).join(' | ')}${pending.length > 8 ? ' | ...' : ''}`
    ].join('\n')
  });
}

main().catch(error => {
  console.error(`[plan-stop-gate] ${error.message}`);
  output();
});
