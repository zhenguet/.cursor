#!/usr/bin/env node
import { readFile, writeFile, mkdir, rename } from 'node:fs/promises';
import { realpathSync } from 'node:fs';
import path from 'node:path';
import { assertNoSymlinkPath, resolveWorkspacePath } from './safe-workspace-path.mjs';

const ROOT = realpathSync(process.cwd());
const STATE_DIR = path.join(ROOT, '.cursor', 'runtime');
const STATE_PATH = path.join(STATE_DIR, 'active-plan.json');
const TODO_HEADING = '## Agent Execution TODO';
const CYCLE_HEADING = '## Review / Fix / Test Cycles';
const REQUIRED_TODO_IDS = Array.from({ length: 12 }, (_, i) => `T${String(i + 1).padStart(2, '0')}`);
const MAX_CYCLES = 3;

function fail(message, code = 1) {
  console.error(message);
  process.exit(code);
}

function parseArgs(argv) {
  const [command, ...tokens] = argv;
  const options = {};
  for (let i = 0; i < tokens.length; i += 1) {
    const token = tokens[i];
    if (!token.startsWith('--')) fail(`Unexpected argument: ${token}`);
    const [rawKey, inlineValue] = token.slice(2).split('=', 2);
    const key = rawKey.replace(/-([a-z])/g, (_, letter) => letter.toUpperCase());
    const value = inlineValue ?? tokens[++i];
    if (value === undefined || value.startsWith('--')) fail(`Missing value for --${rawKey}`);
    options[key] = value;
  }
  return { command, options };
}

function resolveInsideRoot(inputPath) {
  try {
    return resolveWorkspacePath(ROOT, inputPath, 'Workspace file');
  } catch (error) {
    fail(error.message);
  }
}

function getSection(content, heading) {
  const start = content.indexOf(heading);
  if (start < 0) fail(`Plan is missing required section: ${heading}`);
  const bodyStart = start + heading.length;
  const after = content.slice(bodyStart);
  const nextHeading = after.search(/^##\s/m);
  const end = nextHeading < 0 ? content.length : bodyStart + nextHeading;
  return { start: bodyStart, end, text: content.slice(bodyStart, end) };
}

function parseTodos(content) {
  const section = getSection(content, TODO_HEADING);
  const todos = [];
  const pattern = /^\s*-\s+\[([ xX])\]\s+\[(T\d{2})\]\s+(.+)$/gm;
  for (const match of section.text.matchAll(pattern)) {
    todos.push({ id: match[2], done: match[1].toLowerCase() === 'x', label: match[3].trim() });
  }
  const ids = new Set(todos.map(todo => todo.id));
  const missing = REQUIRED_TODO_IDS.filter(id => !ids.has(id));
  const duplicates = todos.map(todo => todo.id).filter((id, index, all) => all.indexOf(id) !== index);
  if (missing.length || duplicates.length) {
    fail(`Invalid plan TODO IDs. Missing: ${missing.join(', ') || 'none'}. Duplicated: ${duplicates.join(', ') || 'none'}.`);
  }
  return todos;
}

async function readState() {
  try {
    assertNoSymlinkPath(ROOT, STATE_PATH, 'Execution state');
    return JSON.parse(await readFile(STATE_PATH, 'utf8'));
  } catch (error) {
    if (error.code === 'ENOENT') fail('No active plan. Activate an approved plan first.', 2);
    fail(`Cannot read execution state: ${error.message}`);
  }
}

async function writeState(state) {
  assertNoSymlinkPath(ROOT, STATE_DIR, 'Execution state directory');
  await mkdir(STATE_DIR, { recursive: true });
  assertNoSymlinkPath(ROOT, STATE_PATH, 'Execution state');
  const temporary = `${STATE_PATH}.tmp`;
  assertNoSymlinkPath(ROOT, temporary, 'Execution state temporary file');
  state.updatedAt = new Date().toISOString();
  await writeFile(temporary, `${JSON.stringify(state, null, 2)}\n`, 'utf8');
  await rename(temporary, STATE_PATH);
}

async function readActivePlan() {
  const state = await readState();
  if (state.status !== 'active') fail(`Plan is not active (status: ${state.status}).`);
  const { resolved } = resolveInsideRoot(state.planPath);
  assertNoSymlinkPath(ROOT, resolved, 'Active plan');
  const content = await readFile(resolved, 'utf8');
  return { state, planPath: resolved, content, todos: parseTodos(content) };
}

function replaceWorkflowStatus(content, status, reason = '') {
  const suffix = reason ? ` — ${reason.replaceAll('|', '/').replaceAll('\n', ' ')}` : '';
  const line = `**Workflow status:** ${status}${suffix}`;
  return /^\*\*Workflow status:\*\*.*$/m.test(content)
    ? content.replace(/^\*\*Workflow status:\*\*.*$/m, line)
    : `${line}\n\n${content}`;
}

function replaceCycleRow(content, number, status, summary) {
  const section = getSection(content, CYCLE_HEADING);
  const before = content.slice(0, section.start);
  const after = content.slice(section.end);
  const safeSummary = (summary || '—').replaceAll('|', '/').replaceAll('\n', ' ').trim();
  const row = new RegExp(`^\\|\\s*${number}\\s*\\|[^\\n]*$`, 'm');
  if (!row.test(section.text)) fail(`Plan cycle table is missing row ${number}.`);
  const body = section.text.replace(row, `| ${number} | ${status} | ${safeSummary} |`);
  return `${before}${body}${after}`;
}

async function activate(options) {
  if (!options.plan) fail('Usage: activate --plan <workspace-relative-plan-path> [--conversation-id <id>]');
  const { resolved, relative } = resolveInsideRoot(options.plan);
  assertNoSymlinkPath(ROOT, resolved, 'Plan file');
  if (!relative.endsWith('.plan.md')) fail('Execution plan must use the .plan.md extension.');

  let existing = null;
  try { existing = JSON.parse(await readFile(STATE_PATH, 'utf8')); } catch (error) { if (error.code !== 'ENOENT') throw error; }
  if (existing?.planPath === relative) {
    if (existing.status === 'active') {
      console.log(`Plan is already active: ${relative}. Resume its unchecked TODOs; execution state was preserved.`);
      return;
    }
    if (existing.status === 'blocked') {
      fail(`Plan is BLOCKED: ${relative}. Resolve the blocker, then run resume --reason <resolution>.`, 2);
    }
    if (existing.status === 'completed') {
      fail(`Plan is already COMPLETED: ${relative}. Do not reactivate or recreate it for the same scope.`, 2);
    }
  }
  if (existing?.status === 'active' && existing.planPath !== relative) {
    fail(`Another plan is already active: ${existing.planPath}. Complete or block it before activating a new plan.`, 2);
  }

  let content = await readFile(resolved, 'utf8');
  const todos = parseTodos(content);
  const byId = new Map(todos.map(todo => [todo.id, todo]));
  for (const id of ['T01', 'T02', 'T03']) {
    if (!byId.get(id)?.done) fail(`Plan preparation item ${id} must be checked before approval.`);
  }
  for (const todo of todos.filter(item => !['T01', 'T02', 'T03'].includes(item.id))) {
    if (todo.done) fail(`Execution item ${todo.id} must remain unchecked until it is completed.`);
  }

  const state = {
    schemaVersion: 1,
    planPath: relative,
    status: 'active',
    conversationId: options.conversationId ?? null,
    cycleCount: 0,
    cycles: [],
    hookFollowups: 0,
    activatedAt: new Date().toISOString(),
    updatedAt: new Date().toISOString()
  };
  const approvalRow = /^\s*-\s+\[ \]\s+\[T04\]/m;
  if (!approvalRow.test(content)) fail('Plan approval TODO [T04] is missing or already checked.');
  content = content.replace(approvalRow, line => line.replace('[ ]', '[x]'));
  content = replaceWorkflowStatus(content, 'IN_PROGRESS');
  assertNoSymlinkPath(ROOT, resolved, 'Plan file');
  await writeFile(resolved, content, 'utf8');
  await writeState(state);
  console.log(`Activated approved plan: ${relative}`);
  console.log(`TODO items: ${todos.length}. Review/fix/test cycle limit: ${MAX_CYCLES}.`);
}

async function tickTodo(id, checked = true) {
  if (!/^T\d{2}$/.test(id)) fail(`Invalid TODO ID: ${id}`);
  const { state, planPath, content } = await readActivePlan();
  const section = getSection(content, TODO_HEADING);
  const before = content.slice(0, section.start);
  const after = content.slice(section.end);
  const pattern = new RegExp(`^(\\s*-\\s+\\[)[ xX](\\]\\s+\\[${id}\\])`, 'm');
  if (!pattern.test(section.text)) fail(`TODO item not found: ${id}`);
  const body = section.text.replace(pattern, `$1${checked ? 'x' : ' '}$2`);
  await writeFile(planPath, `${before}${body}${after}`, 'utf8');
  console.log(`${checked ? 'Checked' : 'Unchecked'} ${id} in ${state.planPath}`);
}


function resetCycleEvidence(content) {
  const evidenceLabels = [
    'Spec/scope reviewer',
    'Defect/regression reviewer',
    'Automated checks',
    'Frontend E2E',
    'Final diff scope audit'
  ];
  let updated = content;
  for (const label of evidenceLabels) {
    const escaped = label.replace(/[.*+?^${}()|[\]\\]/g, '\\async function startCycle(options) {');
    const pattern = new RegExp(`^(-\\s*${escaped}:)\\s*.*#!/usr/bin/env node
import { readFile, writeFile, mkdir, rename } from 'node:fs/promises';
import { realpathSync } from 'node:fs';
import path from 'node:path';
import { assertNoSymlinkPath, resolveWorkspacePath } from './safe-workspace-path.mjs';

const ROOT = realpathSync(process.cwd());
const STATE_DIR = path.join(ROOT, '.cursor', 'runtime');
const STATE_PATH = path.join(STATE_DIR, 'active-plan.json');
const TODO_HEADING = '## Agent Execution TODO';
const CYCLE_HEADING = '## Review / Fix / Test Cycles';
const REQUIRED_TODO_IDS = Array.from({ length: 12 }, (_, i) => `T${String(i + 1).padStart(2, '0')}`);
const MAX_CYCLES = 3;

function fail(message, code = 1) {
  console.error(message);
  process.exit(code);
}

function parseArgs(argv) {
  const [command, ...tokens] = argv;
  const options = {};
  for (let i = 0; i < tokens.length; i += 1) {
    const token = tokens[i];
    if (!token.startsWith('--')) fail(`Unexpected argument: ${token}`);
    const [rawKey, inlineValue] = token.slice(2).split('=', 2);
    const key = rawKey.replace(/-([a-z])/g, (_, letter) => letter.toUpperCase());
    const value = inlineValue ?? tokens[++i];
    if (value === undefined || value.startsWith('--')) fail(`Missing value for --${rawKey}`);
    options[key] = value;
  }
  return { command, options };
}

function resolveInsideRoot(inputPath) {
  try {
    return resolveWorkspacePath(ROOT, inputPath, 'Workspace file');
  } catch (error) {
    fail(error.message);
  }
}

function getSection(content, heading) {
  const start = content.indexOf(heading);
  if (start < 0) fail(`Plan is missing required section: ${heading}`);
  const bodyStart = start + heading.length;
  const after = content.slice(bodyStart);
  const nextHeading = after.search(/^##\s/m);
  const end = nextHeading < 0 ? content.length : bodyStart + nextHeading;
  return { start: bodyStart, end, text: content.slice(bodyStart, end) };
}

function parseTodos(content) {
  const section = getSection(content, TODO_HEADING);
  const todos = [];
  const pattern = /^\s*-\s+\[([ xX])\]\s+\[(T\d{2})\]\s+(.+)$/gm;
  for (const match of section.text.matchAll(pattern)) {
    todos.push({ id: match[2], done: match[1].toLowerCase() === 'x', label: match[3].trim() });
  }
  const ids = new Set(todos.map(todo => todo.id));
  const missing = REQUIRED_TODO_IDS.filter(id => !ids.has(id));
  const duplicates = todos.map(todo => todo.id).filter((id, index, all) => all.indexOf(id) !== index);
  if (missing.length || duplicates.length) {
    fail(`Invalid plan TODO IDs. Missing: ${missing.join(', ') || 'none'}. Duplicated: ${duplicates.join(', ') || 'none'}.`);
  }
  return todos;
}

async function readState() {
  try {
    assertNoSymlinkPath(ROOT, STATE_PATH, 'Execution state');
    return JSON.parse(await readFile(STATE_PATH, 'utf8'));
  } catch (error) {
    if (error.code === 'ENOENT') fail('No active plan. Activate an approved plan first.', 2);
    fail(`Cannot read execution state: ${error.message}`);
  }
}

async function writeState(state) {
  assertNoSymlinkPath(ROOT, STATE_DIR, 'Execution state directory');
  await mkdir(STATE_DIR, { recursive: true });
  assertNoSymlinkPath(ROOT, STATE_PATH, 'Execution state');
  const temporary = `${STATE_PATH}.tmp`;
  assertNoSymlinkPath(ROOT, temporary, 'Execution state temporary file');
  state.updatedAt = new Date().toISOString();
  await writeFile(temporary, `${JSON.stringify(state, null, 2)}\n`, 'utf8');
  await rename(temporary, STATE_PATH);
}

async function readActivePlan() {
  const state = await readState();
  if (state.status !== 'active') fail(`Plan is not active (status: ${state.status}).`);
  const { resolved } = resolveInsideRoot(state.planPath);
  assertNoSymlinkPath(ROOT, resolved, 'Active plan');
  const content = await readFile(resolved, 'utf8');
  return { state, planPath: resolved, content, todos: parseTodos(content) };
}

function replaceWorkflowStatus(content, status, reason = '') {
  const suffix = reason ? ` — ${reason.replaceAll('|', '/').replaceAll('\n', ' ')}` : '';
  const line = `**Workflow status:** ${status}${suffix}`;
  return /^\*\*Workflow status:\*\*.*$/m.test(content)
    ? content.replace(/^\*\*Workflow status:\*\*.*$/m, line)
    : `${line}\n\n${content}`;
}

function replaceCycleRow(content, number, status, summary) {
  const section = getSection(content, CYCLE_HEADING);
  const before = content.slice(0, section.start);
  const after = content.slice(section.end);
  const safeSummary = (summary || '—').replaceAll('|', '/').replaceAll('\n', ' ').trim();
  const row = new RegExp(`^\\|\\s*${number}\\s*\\|[^\\n]*$`, 'm');
  if (!row.test(section.text)) fail(`Plan cycle table is missing row ${number}.`);
  const body = section.text.replace(row, `| ${number} | ${status} | ${safeSummary} |`);
  return `${before}${body}${after}`;
}

async function activate(options) {
  if (!options.plan) fail('Usage: activate --plan <workspace-relative-plan-path> [--conversation-id <id>]');
  const { resolved, relative } = resolveInsideRoot(options.plan);
  assertNoSymlinkPath(ROOT, resolved, 'Plan file');
  if (!relative.endsWith('.plan.md')) fail('Execution plan must use the .plan.md extension.');

  let existing = null;
  try { existing = JSON.parse(await readFile(STATE_PATH, 'utf8')); } catch (error) { if (error.code !== 'ENOENT') throw error; }
  if (existing?.planPath === relative) {
    if (existing.status === 'active') {
      console.log(`Plan is already active: ${relative}. Resume its unchecked TODOs; execution state was preserved.`);
      return;
    }
    if (existing.status === 'blocked') {
      fail(`Plan is BLOCKED: ${relative}. Resolve the blocker, then run resume --reason <resolution>.`, 2);
    }
    if (existing.status === 'completed') {
      fail(`Plan is already COMPLETED: ${relative}. Do not reactivate or recreate it for the same scope.`, 2);
    }
  }
  if (existing?.status === 'active' && existing.planPath !== relative) {
    fail(`Another plan is already active: ${existing.planPath}. Complete or block it before activating a new plan.`, 2);
  }

  let content = await readFile(resolved, 'utf8');
  const todos = parseTodos(content);
  const byId = new Map(todos.map(todo => [todo.id, todo]));
  for (const id of ['T01', 'T02', 'T03']) {
    if (!byId.get(id)?.done) fail(`Plan preparation item ${id} must be checked before approval.`);
  }
  for (const todo of todos.filter(item => !['T01', 'T02', 'T03'].includes(item.id))) {
    if (todo.done) fail(`Execution item ${todo.id} must remain unchecked until it is completed.`);
  }

  const state = {
    schemaVersion: 1,
    planPath: relative,
    status: 'active',
    conversationId: options.conversationId ?? null,
    cycleCount: 0,
    cycles: [],
    hookFollowups: 0,
    activatedAt: new Date().toISOString(),
    updatedAt: new Date().toISOString()
  };
  const approvalRow = /^\s*-\s+\[ \]\s+\[T04\]/m;
  if (!approvalRow.test(content)) fail('Plan approval TODO [T04] is missing or already checked.');
  content = content.replace(approvalRow, line => line.replace('[ ]', '[x]'));
  content = replaceWorkflowStatus(content, 'IN_PROGRESS');
  assertNoSymlinkPath(ROOT, resolved, 'Plan file');
  await writeFile(resolved, content, 'utf8');
  await writeState(state);
  console.log(`Activated approved plan: ${relative}`);
  console.log(`TODO items: ${todos.length}. Review/fix/test cycle limit: ${MAX_CYCLES}.`);
}

async function tickTodo(id, checked = true) {
  if (!/^T\d{2}$/.test(id)) fail(`Invalid TODO ID: ${id}`);
  const { state, planPath, content } = await readActivePlan();
  const section = getSection(content, TODO_HEADING);
  const before = content.slice(0, section.start);
  const after = content.slice(section.end);
  const pattern = new RegExp(`^(\\s*-\\s+\\[)[ xX](\\]\\s+\\[${id}\\])`, 'm');
  if (!pattern.test(section.text)) fail(`TODO item not found: ${id}`);
  const body = section.text.replace(pattern, `$1${checked ? 'x' : ' '}$2`);
  await writeFile(planPath, `${before}${body}${after}`, 'utf8');
  console.log(`${checked ? 'Checked' : 'Unchecked'} ${id} in ${state.planPath}`);
}

, 'm');
    if (!pattern.test(updated)) fail(`Verification Evidence is missing: ${label}`);
    updated = updated.replace(pattern, '$1 PENDING');
  }
  const section = getSection(updated, TODO_HEADING);
  const before = updated.slice(0, section.start);
  const after = updated.slice(section.end);
  let body = section.text;
  for (let number = 6; number <= 12; number += 1) {
    const id = `T${String(number).padStart(2, '0')}`;
    const pattern = new RegExp(`^(\\s*-\\s*\\[)[xX](\\]\\s+\\[${id}\\])`, 'm');
    body = body.replace(pattern, '$1 $2');
  }
  return `${before}${body}${after}`;
}

async function startCycle(options) {
  const { state, planPath, content, todos } = await readActivePlan();
  const implementation = todos.find(todo => todo.id === 'T05');
  if (!implementation?.done) fail('Cannot start review/test cycle before implementation TODO T05 is complete.', 2);
  if (state.cycleCount >= MAX_CYCLES) fail(`Maximum of ${MAX_CYCLES} review/fix/test cycles reached. Mark the plan BLOCKED; do not start another cycle.`, 2);
  const last = state.cycles.at(-1);
  if (last && last.status === 'IN_PROGRESS') fail(`Cycle ${last.number} is already in progress.`);
  if (last && last.result === 'PASS') fail('The previous cycle passed; the plan should be completed, not restarted.');
  state.cycleCount += 1;
  const reason = options.reason ?? 'Review/fix/test cycle';
  const resetContent = resetCycleEvidence(content);
  state.cycles.push({
    number: state.cycleCount,
    status: 'IN_PROGRESS',
    reason,
    startedAt: new Date().toISOString(),
    finishedAt: null,
    result: null,
    summary: null
  });
  const cycleContent = replaceCycleRow(resetContent, state.cycleCount, 'IN_PROGRESS', reason);
  assertNoSymlinkPath(ROOT, planPath, 'Active plan');
  await writeFile(planPath, cycleContent, 'utf8');
  await writeState(state);
  console.log(`Started cycle ${state.cycleCount}/${MAX_CYCLES}.`);
}

async function finishCycle(options) {
  const result = String(options.result ?? '').toUpperCase();
  if (!['PASS', 'FINDINGS', 'BLOCKED'].includes(result)) fail('Usage: cycle-finish --result PASS|FINDINGS|BLOCKED --summary <text>');
  if (!options.summary?.trim()) fail('Cycle summary is required.');
  const { state, planPath, content, todos } = await readActivePlan();
  const cycle = state.cycles.at(-1);
  if (!cycle || cycle.status !== 'IN_PROGRESS') fail('No in-progress cycle to finish.');
  if (result === 'PASS') {
    const evidence = getSection(content, '## Verification Evidence').text;
    const cycleChecks = [
      ['Spec/scope reviewer', /^-\s+Spec\/scope reviewer:\s+PASS\s*$/m],
      ['Defect/regression reviewer', /^-\s+Defect\/regression reviewer:\s+PASS\s*$/m],
      ['Automated checks', /^-\s+Automated checks:\s+PASS\s*$/m],
      ['Frontend E2E', /^-\s+Frontend E2E:\s+(?:PASS|N\/A\s+—\s+.+)\s*$/m]
    ];
    const missing = cycleChecks.filter(([, pattern]) => !pattern.test(evidence)).map(([label]) => label);
    const requiredTodos = ['T06', 'T07', 'T08', 'T09', 'T10'];
    const incompleteTodos = requiredTodos.filter(id => !todos.find(todo => todo.id === id)?.done);
    if (missing.length || incompleteTodos.length) {
      const reasons = [];
      if (missing.length) reasons.push('verification evidence: ' + missing.join(', '));
      if (incompleteTodos.length) reasons.push('unchecked TODOs: ' + incompleteTodos.join(', '));
      fail('Cannot mark cycle PASS. ' + reasons.join('; '), 2);
    }
  }
  cycle.status = result;
  cycle.result = result;
  cycle.summary = options.summary.trim();
  cycle.finishedAt = new Date().toISOString();
  let nextContent = replaceCycleRow(content, cycle.number, result, cycle.summary);
  if (result === 'BLOCKED') {
    state.status = 'blocked';
    state.blockReason = cycle.summary;
    nextContent = replaceWorkflowStatus(nextContent, 'BLOCKED', cycle.summary);
  }
  assertNoSymlinkPath(ROOT, planPath, 'Active plan');
  await writeFile(planPath, nextContent, 'utf8');
  await writeState(state);
  console.log(`Cycle ${cycle.number} finished: ${result}.`);
}

function hasVerificationEvidence(content) {
  const section = getSection(content, '## Verification Evidence').text;
  const required = [
    ['Spec/scope reviewer', /^-\s+Spec\/scope reviewer:\s+PASS\s*$/m],
    ['Defect/regression reviewer', /^-\s+Defect\/regression reviewer:\s+PASS\s*$/m],
    ['Automated checks', /^-\s+Automated checks:\s+PASS\s*$/m],
    ['Frontend E2E', /^-\s+Frontend E2E:\s+(?:PASS|N\/A\s+—\s+.+)\s*$/m],
    ['Final diff scope audit', /^-\s+Final diff scope audit:\s+PASS\s*$/m]
  ];
  const missing = required.filter(([, pattern]) => !pattern.test(section)).map(([label]) => label);
  return missing.length ? { ok: false, reason: `Verification evidence incomplete: ${missing.join(', ')}` } : { ok: true };
}

async function complete() {
  const { state, planPath, content, todos } = await readActivePlan();
  const pending = todos.filter(todo => !todo.done);
  if (pending.length) fail(`Cannot complete. Unchecked TODOs: ${pending.map(todo => `[${todo.id}] ${todo.label}`).join('; ')}`, 2);
  const cycle = state.cycles.at(-1);
  if (!cycle || cycle.result !== 'PASS') fail('Cannot complete: latest review/fix/test cycle must finish with PASS.', 2);
  if (state.cycleCount < 1 || state.cycleCount > MAX_CYCLES) fail(`Invalid cycle count: ${state.cycleCount}.`);
  const evidence = hasVerificationEvidence(content);
  if (!evidence.ok) fail(`Cannot complete: ${evidence.reason}.`, 2);
  state.status = 'completed';
  state.completedAt = new Date().toISOString();
  await writeFile(planPath, replaceWorkflowStatus(content, 'COMPLETED'), 'utf8');
  await writeState(state);
  console.log(`COMPLETED: ${state.planPath}`);
}

async function resume(options) {
  if (!options.reason?.trim()) fail('Usage: resume --reason <how the blocker was resolved>');
  const state = await readState();
  if (state.status !== 'blocked') fail(`Cannot resume a plan unless it is BLOCKED (current status: ${state.status}).`, 2);
  const { resolved } = resolveInsideRoot(state.planPath);
  assertNoSymlinkPath(ROOT, resolved, 'Active plan');
  const content = await readFile(resolved, 'utf8');
  parseTodos(content);
  const lastCycle = state.cycles.at(-1);
  if (state.cycleCount >= MAX_CYCLES && lastCycle?.result !== 'PASS' && lastCycle?.status !== 'IN_PROGRESS') {
    fail(`Cannot resume review work: the maximum of ${MAX_CYCLES} review/fix/test cycles has been reached.`, 2);
  }

  state.status = 'active';
  state.blockReason = null;
  state.resumeReason = options.reason.trim();
  state.resumedAt = new Date().toISOString();
  state.hookFollowups = 0;
  assertNoSymlinkPath(ROOT, resolved, 'Active plan');
  await writeFile(resolved, replaceWorkflowStatus(content, 'IN_PROGRESS', `resumed: ${state.resumeReason}`), 'utf8');
  await writeState(state);
  console.log(`Resumed existing plan: ${state.planPath}. Existing TODOs and cycle history were preserved.`);
}

async function block(options) {
  if (!options.reason?.trim()) fail('Usage: block --reason <why the task cannot continue>');
  const { state, planPath, content } = await readActivePlan();
  state.status = 'blocked';
  state.blockReason = options.reason.trim();
  assertNoSymlinkPath(ROOT, planPath, 'Active plan');
  await writeFile(planPath, replaceWorkflowStatus(content, 'BLOCKED', state.blockReason), 'utf8');
  await writeState(state);
  console.log(`BLOCKED: ${state.blockReason}`);
}

async function main() {
  const { command, options } = parseArgs(process.argv.slice(2));
  switch (command) {
    case 'activate': return activate(options);
    case 'tick': return tickTodo(options.id, true);
    case 'untick': return tickTodo(options.id, false);
    case 'cycle-start': return startCycle(options);
    case 'cycle-finish': return finishCycle(options);
    case 'complete': return complete();
    case 'block': return block(options);
    case 'resume': return resume(options);
    case 'status': return console.log(JSON.stringify(await readState(), null, 2));
    default: fail('Commands: activate, tick, untick, cycle-start, cycle-finish, complete, block, resume, status');
  }
}

main().catch(error => fail(error.message));
