import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, mkdir, readFile, rm, symlink, writeFile } from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';

const PLAN_STATE_SCRIPT = fileURLToPath(new URL('../plan-state.mjs', import.meta.url));
const STOP_HOOK_SCRIPT = fileURLToPath(new URL('../../hooks/plan-stop-gate.mjs', import.meta.url));

function createPlan() {
  const todos = [
    '[x] [T01] Authoritative source and requested behaviors are identified.',
    '[x] [T02] In-scope requirements and separate out-of-scope register are complete.',
    '[x] [T03] Risk contract is complete, or N/A is justified.',
    '[ ] [T04] User approval received; execution state registered.',
    '[ ] [T05] Approved implementation and supporting tests are complete.',
    '[ ] [T06] Spec/scope review passed against the full diff.',
    '[ ] [T07] Independent defect/regression review passed.',
    '[ ] [T08] In-scope findings are resolved; out-of-scope findings are recorded.',
    '[ ] [T09] Required automated checks passed.',
    '[ ] [T10] Frontend E2E passed, or N/A is justified.',
    '[ ] [T11] Final full-diff scope audit passed.',
    '[ ] [T12] Final report and evidence are complete.'
  ];
  return `# Test plan

**Workflow status:** AWAITING_APPROVAL

## Agent Execution TODO

${todos.map(item => `- ${item}`).join('\n')}

## Review / Fix / Test Cycles

| Cycle | Status | Summary |
|---|---|---|
| 1 | NOT_STARTED | — |
| 2 | NOT_STARTED | — |
| 3 | NOT_STARTED | — |

## Verification Evidence

- Spec/scope reviewer: PASS
- Defect/regression reviewer: PASS
- Automated checks: PASS
- Frontend E2E: N/A — backend-only test
- Final diff scope audit: PASS
`;
}

async function fixture(t) {
  const root = await mkdtemp(path.join(os.tmpdir(), 'cursor-plan-state-'));
  const planPath = path.join(root, '.cursor', 'plans', 'task.plan.md');
  await mkdir(path.dirname(planPath), { recursive: true });
  await writeFile(planPath, createPlan(), 'utf8');
  t.after(() => rm(root, { recursive: true, force: true }));
  return { root, planPath, relativePlan: '.cursor/plans/task.plan.md' };
}

function runScript(script, args, cwd) {
  return spawnSync(process.execPath, [script, ...args], { cwd, encoding: 'utf8' });
}

function activate(root, relativePlan = '.cursor/plans/task.plan.md') {
  return runScript(PLAN_STATE_SCRIPT, ['activate', '--plan', relativePlan], root);
}

async function readState(root) {
  return JSON.parse(await readFile(path.join(root, '.cursor', 'runtime', 'active-plan.json'), 'utf8'));
}

function markImplemented(root) {
  return runScript(PLAN_STATE_SCRIPT, ['tick', '--id', 'T05'], root);
}

test('activation checks preparation items and checks approval item T04', async t => {
  const { root, planPath } = await fixture(t);
  const result = activate(root);
  assert.equal(result.status, 0, result.stderr);
  const plan = await readFile(planPath, 'utf8');
  assert.match(plan, /\[x\] \[T04\]/);
  assert.match(plan, /Workflow status:\*\* IN_PROGRESS/);
  const state = await readState(root);
  assert.equal(state.status, 'active');
  assert.equal(state.cycleCount, 0);

  const repeatedActivation = activate(root);
  assert.equal(repeatedActivation.status, 0, repeatedActivation.stderr);
  assert.match(repeatedActivation.stdout, /already active/);
  const preservedState = await readState(root);
  assert.equal(preservedState.cycleCount, 0);
  assert.equal(preservedState.status, 'active');
});

test('cycle manager refuses a fourth review/fix/test cycle', async t => {
  const { root } = await fixture(t);
  assert.equal(activate(root).status, 0);
  const missingImplementation = runScript(PLAN_STATE_SCRIPT, ['cycle-start', '--reason', 'Must not start'], root);
  assert.equal(missingImplementation.status, 2);
  assert.match(missingImplementation.stderr, /implementation TODO T05/);
  assert.equal(markImplemented(root).status, 0);

  for (let cycle = 1; cycle <= 3; cycle += 1) {
    const start = runScript(PLAN_STATE_SCRIPT, ['cycle-start', '--reason', `Cycle ${cycle}`], root);
    assert.equal(start.status, 0, start.stderr);
    const finish = runScript(PLAN_STATE_SCRIPT, ['cycle-finish', '--result', 'FINDINGS', '--summary', `Finding remains after cycle ${cycle}`], root);
    assert.equal(finish.status, 0, finish.stderr);
  }

  const fourth = runScript(PLAN_STATE_SCRIPT, ['cycle-start', '--reason', 'Must be rejected'], root);
  assert.equal(fourth.status, 2);
  assert.match(fourth.stderr, /Maximum of 3/);
});

test('cycle PASS requires reviewers, automated checks, frontend E2E, and final diff audit', async t => {
  const { root } = await fixture(t);
  assert.equal(activate(root).status, 0);
  assert.equal(markImplemented(root).status, 0);
  assert.equal(runScript(PLAN_STATE_SCRIPT, ['cycle-start', '--reason', 'Initial checks'], root).status, 0);

  const planPath = path.join(root, '.cursor', 'plans', 'task.plan.md');
  let plan = await readFile(planPath, 'utf8');
  plan = plan.replace('- Spec/scope reviewer: PASS', '- Spec/scope reviewer: PENDING');
  await writeFile(planPath, plan, 'utf8');

  const rejected = runScript(PLAN_STATE_SCRIPT, ['cycle-finish', '--result', 'PASS', '--summary', 'Must not pass'], root);
  assert.equal(rejected.status, 2);
  assert.match(rejected.stderr, /Spec\/scope reviewer/);
  let currentPlan = await readFile(planPath, 'utf8');
  currentPlan = currentPlan.replace('Spec/scope reviewer: PENDING', 'Spec/scope reviewer: PASS');
  currentPlan = currentPlan.replace('Defect/regression reviewer: PENDING', 'Defect/regression reviewer: PASS');
  currentPlan = currentPlan.replace('Automated checks: PENDING', 'Automated checks: PASS');
  currentPlan = currentPlan.replace('Frontend E2E: PENDING', 'Frontend E2E: N/A — documentation-only test fixture');
  await writeFile(planPath, currentPlan, 'utf8');
  for (let i = 6; i <= 10; i += 1) {
    const id = `T${String(i).padStart(2, '0')}`;
    assert.equal(runScript(PLAN_STATE_SCRIPT, ['tick', '--id', id], root).status, 0);
  }
  const missingAudit = runScript(PLAN_STATE_SCRIPT, ['cycle-finish', '--result', 'PASS', '--summary', 'Must wait for final audit'], root);
  assert.equal(missingAudit.status, 2);
  assert.match(missingAudit.stderr, /T11/);

  assert.equal(runScript(PLAN_STATE_SCRIPT, ['tick', '--id', 'T11'], root).status, 0);
  let auditedPlan = await readFile(planPath, 'utf8');
  auditedPlan = auditedPlan.replace('Final diff scope audit: PASS', 'Final diff scope audit: PENDING');
  await writeFile(planPath, auditedPlan, 'utf8');
  const missingAuditEvidence = runScript(PLAN_STATE_SCRIPT, ['cycle-finish', '--result', 'PASS', '--summary', 'Must have audit evidence'], root);
  assert.equal(missingAuditEvidence.status, 2);
  assert.match(missingAuditEvidence.stderr, /Final diff scope audit/);

  auditedPlan = auditedPlan.replace('Final diff scope audit: PENDING', 'Final diff scope audit: PASS');
  await writeFile(planPath, auditedPlan, 'utf8');
  const passed = runScript(PLAN_STATE_SCRIPT, ['cycle-finish', '--result', 'PASS', '--summary', 'Fresh reviews, tests, and final audit passed'], root);
  assert.equal(passed.status, 0, passed.stderr);
});

test('completion requires all TODO items, a passing cycle, and verification evidence', async t => {
  const { root, planPath } = await fixture(t);
  assert.equal(activate(root).status, 0);
  assert.equal(markImplemented(root).status, 0);
  assert.equal(runScript(PLAN_STATE_SCRIPT, ['cycle-start', '--reason', 'Initial checks'], root).status, 0);
  let initialPlan = await readFile(planPath, 'utf8');
  initialPlan = initialPlan.replace('Spec/scope reviewer: PENDING', 'Spec/scope reviewer: PASS');
  initialPlan = initialPlan.replace('Defect/regression reviewer: PENDING', 'Defect/regression reviewer: PASS');
  initialPlan = initialPlan.replace('Automated checks: PENDING', 'Automated checks: PASS');
  initialPlan = initialPlan.replace('Frontend E2E: PENDING', 'Frontend E2E: N/A — backend-only test');
  initialPlan = initialPlan.replace('Final diff scope audit: PENDING', 'Final diff scope audit: PASS');
  await writeFile(planPath, initialPlan, 'utf8');
  for (let i = 6; i <= 11; i += 1) {
    const id = `T${String(i).padStart(2, '0')}`;
    assert.equal(runScript(PLAN_STATE_SCRIPT, ['tick', '--id', id], root).status, 0);
  }
  assert.equal(runScript(PLAN_STATE_SCRIPT, ['cycle-finish', '--result', 'PASS', '--summary', 'Reviews, tests, and final audit passed'], root).status, 0);

  const premature = runScript(PLAN_STATE_SCRIPT, ['complete'], root);
  assert.equal(premature.status, 2);
  assert.match(premature.stderr, /Unchecked TODOs/);

  let finalPlan = await readFile(planPath, 'utf8');
  finalPlan = finalPlan.replace('Final diff scope audit: PENDING', 'Final diff scope audit: PASS');
  await writeFile(planPath, finalPlan, 'utf8');

  for (let i = 5; i <= 12; i += 1) {
    const id = `T${String(i).padStart(2, '0')}`;
    const tick = runScript(PLAN_STATE_SCRIPT, ['tick', '--id', id], root);
    assert.equal(tick.status, 0, tick.stderr);
  }

  const complete = runScript(PLAN_STATE_SCRIPT, ['complete'], root);
  assert.equal(complete.status, 0, complete.stderr);
  const state = await readState(root);
  assert.equal(state.status, 'completed');
  const plan = await readFile(planPath, 'utf8');
  assert.match(plan, /Workflow status:\*\* COMPLETED/);
});

test('resuming a blocked plan preserves its TODOs and review-cycle history', async t => {
  const { root, planPath } = await fixture(t);
  assert.equal(activate(root).status, 0);
  assert.equal(markImplemented(root).status, 0);
  assert.equal(runScript(PLAN_STATE_SCRIPT, ['cycle-start', '--reason', 'Initial review'], root).status, 0);
  assert.equal(runScript(PLAN_STATE_SCRIPT, ['cycle-finish', '--result', 'FINDINGS', '--summary', 'External dependency unavailable'], root).status, 0);
  assert.equal(runScript(PLAN_STATE_SCRIPT, ['block', '--reason', 'Waiting for dependency'], root).status, 0);

  const before = await readState(root);
  const resumed = runScript(PLAN_STATE_SCRIPT, ['resume', '--reason', 'Dependency is available again'], root);
  assert.equal(resumed.status, 0, resumed.stderr);
  assert.match(resumed.stdout, /Existing TODOs and cycle history were preserved/);

  const after = await readState(root);
  assert.equal(after.status, 'active');
  assert.equal(after.cycleCount, before.cycleCount);
  assert.equal(after.cycles.length, before.cycles.length);
  assert.equal(after.cycles[0].result, 'FINDINGS');
  assert.equal(after.blockReason, null);
  assert.equal(after.resumeReason, 'Dependency is available again');
  const plan = await readFile(planPath, 'utf8');
  assert.match(plan, /\[x\] \[T04\]/);
  assert.match(plan, /\[x\] \[T05\]/);
  assert.match(plan, /Workflow status:\*\* IN_PROGRESS/);
});

test('resume continues an already-started third cycle without opening a fourth', async t => {
  const { root } = await fixture(t);
  assert.equal(activate(root).status, 0);
  assert.equal(markImplemented(root).status, 0);

  for (let cycle = 1; cycle <= 2; cycle += 1) {
    assert.equal(runScript(PLAN_STATE_SCRIPT, ['cycle-start', '--reason', `Cycle ${cycle}`], root).status, 0);
    assert.equal(runScript(PLAN_STATE_SCRIPT, ['cycle-finish', '--result', 'FINDINGS', '--summary', `Findings ${cycle}`], root).status, 0);
  }
  assert.equal(runScript(PLAN_STATE_SCRIPT, ['cycle-start', '--reason', 'Cycle 3'], root).status, 0);
  assert.equal(runScript(PLAN_STATE_SCRIPT, ['block', '--reason', 'Stop-hook follow-up limit'], root).status, 0);

  const resumed = runScript(PLAN_STATE_SCRIPT, ['resume', '--reason', 'Continue the existing third cycle'], root);
  assert.equal(resumed.status, 0, resumed.stderr);
  const state = await readState(root);
  assert.equal(state.status, 'active');
  assert.equal(state.cycleCount, 3);
  assert.equal(state.cycles[2].status, 'IN_PROGRESS');

  const fourthCycle = runScript(PLAN_STATE_SCRIPT, ['cycle-start', '--reason', 'Must not start cycle 4'], root);
  assert.equal(fourthCycle.status, 2);
  assert.match(fourthCycle.stderr, /Maximum of 3/);
});

test('starting a new review cycle invalidates prior evidence and review TODOs', async t => {
  const { root, planPath } = await fixture(t);
  assert.equal(activate(root).status, 0);
  assert.equal(markImplemented(root).status, 0);
  assert.equal(runScript(PLAN_STATE_SCRIPT, ['cycle-start', '--reason', 'Cycle 1'], root).status, 0);
  let firstPlan = await readFile(planPath, 'utf8');
  firstPlan = firstPlan.replace('Spec/scope reviewer: PENDING', 'Spec/scope reviewer: PASS');
  firstPlan = firstPlan.replace('Defect/regression reviewer: PENDING', 'Defect/regression reviewer: PASS');
  firstPlan = firstPlan.replace('Automated checks: PENDING', 'Automated checks: PASS');
  firstPlan = firstPlan.replace('Frontend E2E: PENDING', 'Frontend E2E: N/A — no UI behavior changed');
  firstPlan = firstPlan.replace('Final diff scope audit: PENDING', 'Final diff scope audit: PASS');
  await writeFile(planPath, firstPlan, 'utf8');
  for (let i = 6; i <= 10; i += 1) {
    assert.equal(runScript(PLAN_STATE_SCRIPT, ['tick', '--id', `T${String(i).padStart(2, '0')}`], root).status, 0);
  }
  assert.equal(runScript(PLAN_STATE_SCRIPT, ['cycle-finish', '--result', 'FINDINGS', '--summary', 'One in-scope finding requires correction'], root).status, 0);
  const second = runScript(PLAN_STATE_SCRIPT, ['cycle-start', '--reason', 'Cycle 2 after correction'], root);
  assert.equal(second.status, 0, second.stderr);
  const plan = await readFile(planPath, 'utf8');
  const evidence = plan.split('## Verification Evidence')[1];
  for (const label of ['Spec/scope reviewer', 'Defect/regression reviewer', 'Automated checks', 'Frontend E2E', 'Final diff scope audit']) {
    assert.match(evidence, new RegExp(label.replace('/', '\\/') + ': PENDING'));
  }
  for (let i = 6; i <= 12; i += 1) {
    assert.match(plan, new RegExp(`- \\[ \\] \\[T${String(i).padStart(2, '0')}\\]`));
  }
});

test('plan activation rejects symlinked plan and runtime paths', async t => {
  const first = await fixture(t);
  const outsidePlan = path.join(first.root, 'outside.plan.md');
  await writeFile(outsidePlan, await readFile(first.planPath, 'utf8'), 'utf8');
  await rm(first.planPath);
  await symlink(outsidePlan, first.planPath);
  const linkedPlan = activate(first.root, first.relativePlan);
  assert.notEqual(linkedPlan.status, 0);
  assert.match(linkedPlan.stderr, /symbolic link/i);

  const second = await fixture(t);
  const outsideRuntime = path.join(second.root, 'outside-runtime');
  await mkdir(outsideRuntime);
  await symlink(outsideRuntime, path.join(second.root, '.cursor', 'runtime'));
  const linkedRuntime = activate(second.root, second.relativePlan);
  assert.notEqual(linkedRuntime.status, 0);
  assert.match(linkedRuntime.stderr, /symbolic link/i);
  assert.match(await readFile(second.planPath, 'utf8'), /AWAITING_APPROVAL/);
});

test('completed plans cannot be activated again for the same scope', async t => {
  const { root } = await fixture(t);
  assert.equal(activate(root).status, 0);
  assert.equal(markImplemented(root).status, 0);
  assert.equal(runScript(PLAN_STATE_SCRIPT, ['cycle-start', '--reason', 'Initial checks'], root).status, 0);
  const planPath = path.join(root, '.cursor', 'plans', 'task.plan.md');
  let plan = await readFile(planPath, 'utf8');
  plan = plan.replace('Spec/scope reviewer: PENDING', 'Spec/scope reviewer: PASS');
  plan = plan.replace('Defect/regression reviewer: PENDING', 'Defect/regression reviewer: PASS');
  plan = plan.replace('Automated checks: PENDING', 'Automated checks: PASS');
  plan = plan.replace('Frontend E2E: PENDING', 'Frontend E2E: N/A — no UI behavior changed');
  plan = plan.replace('Final diff scope audit: PENDING', 'Final diff scope audit: PASS');
  await writeFile(planPath, plan, 'utf8');
  for (let i = 6; i <= 11; i += 1) {
    assert.equal(runScript(PLAN_STATE_SCRIPT, ['tick', '--id', `T${String(i).padStart(2, '0')}`], root).status, 0);
  }
  assert.equal(runScript(PLAN_STATE_SCRIPT, ['cycle-finish', '--result', 'PASS', '--summary', 'Checks and final audit passed'], root).status, 0);
  for (let i = 5; i <= 12; i += 1) {
    assert.equal(runScript(PLAN_STATE_SCRIPT, ['tick', '--id', `T${String(i).padStart(2, '0')}`], root).status, 0);
  }
  assert.equal(runScript(PLAN_STATE_SCRIPT, ['complete'], root).status, 0);
  const repeated = activate(root);
  assert.equal(repeated.status, 2);
  assert.match(repeated.stderr, /already COMPLETED/);
});

test('stop hook requests continuation only for an active incomplete plan', async t => {
  const { root } = await fixture(t);
  assert.equal(activate(root).status, 0);

  const input = JSON.stringify({ status: 'completed', loop_count: 0, conversation_id: 'chat-test' });
  const hook = spawnSync(process.execPath, [STOP_HOOK_SCRIPT], { cwd: root, input, encoding: 'utf8' });
  assert.equal(hook.status, 0, hook.stderr);
  const output = JSON.parse(hook.stdout);
  assert.match(output.followup_message, /Execution plan is still active/);
  assert.match(output.followup_message, /\[T05\]/);

  const state = await readState(root);
  assert.equal(state.conversationId, 'chat-test');

  state.status = 'completed';
  await writeFile(path.join(root, '.cursor', 'runtime', 'active-plan.json'), JSON.stringify(state), 'utf8');
  const completedHook = spawnSync(process.execPath, [STOP_HOOK_SCRIPT], { cwd: root, input, encoding: 'utf8' });
  assert.deepEqual(JSON.parse(completedHook.stdout), {});
});

test('stop hook marks an active plan BLOCKED when follow-up limit is exhausted', async t => {
  const { root, planPath } = await fixture(t);
  assert.equal(activate(root).status, 0);

  const input = JSON.stringify({ status: 'completed', loop_count: 5, conversation_id: 'chat-limit' });
  const hook = spawnSync(process.execPath, [STOP_HOOK_SCRIPT], { cwd: root, input, encoding: 'utf8' });
  assert.equal(hook.status, 0, hook.stderr);
  assert.deepEqual(JSON.parse(hook.stdout), {});

  const state = await readState(root);
  assert.equal(state.status, 'blocked');
  assert.match(state.blockReason, /continuation limit reached/);
  const plan = await readFile(planPath, 'utf8');
  assert.match(plan, /Workflow status:\*\* BLOCKED/);
});
