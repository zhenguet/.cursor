# AUTONOMOUS EXECUTION

## Trigger

Load this workflow for every approved implementation plan, regardless of risk level. It owns the plan TODO structure, post-approval orchestration, cycle accounting, and Cursor stop-hook handoff.

Global scope, risk, approval, and completion policy lives in `AGENTS.md`. Review findings live in `review-output-baseline.md`; test design and E2E requirements live in `testing.md`.

## Plan requirements

Every implementation `*.plan.md` MUST include all sections below. The plan is the visible task ledger for both the user and the agent.

- Preserve task-specific requirements, file changes, dependencies, risks, assumptions, and out-of-scope observations above the execution ledger.
- Mark T01–T03 complete while preparing the plan. They confirm the source, scope ledger, and risk contract (or a justified N/A for Quick/Trivial).
- Leave T04–T12 unchecked until the corresponding work is actually completed.
- Add task-specific items as T13, T14, ... when needed. Never mark an item complete in advance.
- After each item is completed, update its checkbox immediately with the plan-state command. Do not wait until the end to tick several items from memory.
- Keep the cycle log and verification evidence current. Do not replace an actual result with an expected result.

### Required plan block

Copy this block into every implementation plan, adapting only the status and task-specific items:

```markdown
**Workflow status:** AWAITING_APPROVAL

## Agent Execution TODO

- [x] [T01] Authoritative source and requested behaviors are identified.
- [x] [T02] In-scope requirements and separate out-of-scope register are complete.
- [x] [T03] Risk contract is complete, or N/A is justified for Quick/Trivial work.
- [ ] [T04] User approval received; execution state registered.
- [ ] [T05] Approved implementation and supporting tests are complete.
- [ ] [T06] Spec/scope review passed against the full diff.
- [ ] [T07] Independent defect/regression review passed.
- [ ] [T08] All in-scope findings are resolved; out-of-scope findings are recorded separately.
- [ ] [T09] Required automated tests, build, typecheck, and lint checks passed.
- [ ] [T10] Frontend E2E passed, or N/A is justified because no runtime/UI behavior changed.
- [ ] [T11] Final full-diff scope audit passed after the last code change.
- [ ] [T12] Verification evidence and final report are complete.

## Review / Fix / Test Cycles

| Cycle | Status | Summary |
|---|---|---|
| 1 | NOT_STARTED | — |
| 2 | NOT_STARTED | — |
| 3 | NOT_STARTED | — |

## Verification Evidence

- Spec/scope reviewer: PENDING
- Defect/regression reviewer: PENDING
- Automated checks: PENDING
- Frontend E2E: PENDING
- Final diff scope audit: PENDING
```

## Approval and activation

Before approval, remain in PLAN mode: do not edit implementation files.

After the user approves the plan:

1. Switch from PLAN to IMPLEMENT without asking the user to repeat the implementation request.
2. Register the approved plan exactly once:

   ```powershell
   node .cursor/scripts/plan-state.mjs activate --plan ".cursor/plans/<feature>.plan.md"
   ```

   Replace the path with the actual workspace-relative plan path. The command marks T04 complete and creates the ignored runtime state file.
3. If activation reports another active plan, do not overwrite its state. Complete or explicitly block that plan first.
4. Begin implementation. The stop hook is inactive until an approved plan is registered.

The workspace supports one active plan execution at a time. Do not run two plan-based implementation agents concurrently in the same workspace because they would share the active-plan state.

## Automatic execution sequence

1. **Implement:** make only changes mapped to approved requirement IDs. Update T05 when implementation and required supporting tests are ready for review.
2. **Start cycle 1:** immediately before the initial review/test pass, run:

   ```powershell
   node .cursor/scripts/plan-state.mjs cycle-start --reason "Initial review and test"
   ```

3. **Pass A — Spec/scope:** invoke `spec-scope-reviewer` with a clean context. Supply the authoritative source, approved plan, base commit, and full diff. Reviewer must be read-only.
4. **Pass B — Defect/regression:** invoke `defect-regression-reviewer` in a separate clean context. Supply the same authoritative source, approved plan, base commit, full diff, and relevant test evidence. Do not supply the implementer's explanation or Pass A conclusion as a substitute for inspecting the code.
5. Run both reviewers in parallel when the runtime supports parallel subagents. The two reviewer agents MUST remain read-only.
6. Classify findings IN-SCOPE / OUT-OF-SCOPE / UNCERTAIN. Fix proven IN-SCOPE findings only. Revert unrequested changes introduced by the current diff. Record pre-existing out-of-scope issues separately. Stop for a scope decision when classification is uncertain.
7. Run the required automated tests. For frontend runtime/UI changes, run the approved user journey through Chrome DevTools MCP and inspect UI state, console, and relevant network requests.
8. Finish the current cycle:
   - Use `PASS` only when both review passes are clear of actionable in-scope findings and required tests pass.
   - Use `FINDINGS` when an in-scope finding requires correction and another cycle is needed.
   - Use `BLOCKED` when progress is unsafe or impossible.

   ```powershell
   node .cursor/scripts/plan-state.mjs cycle-finish --result PASS --summary "Both reviews clear; required tests passed"
   ```

9. If the cycle result is FINDINGS, correct only the in-scope finding, then start the next cycle. A new cycle includes correction, both fresh-context review passes, and retesting:

   ```powershell
   node .cursor/scripts/plan-state.mjs cycle-start --reason "Fix findings from cycle 1; re-review and retest"
   ```

10. Repeat until PASS, a no-progress stop, a decision gate, or the hard three-cycle limit. Never start cycle 4.
11. Tick T06–T10 as the actual review and test work completes. Tick T11 only after auditing the complete final diff after the last code change.
12. Complete the Verification Evidence fields with actual reviewer verdicts, test results, and E2E PASS or a specific N/A reason.
13. Tick T12, then run the final gate:

   ```powershell
   node .cursor/scripts/plan-state.mjs complete
   ```

   The command rejects completion when any required TODO is unchecked, the latest cycle is not PASS, or required verification evidence is missing.
14. Report COMPLETED only after this command succeeds. Otherwise report BLOCKED or NEEDS_DECISION and list unresolved items.

## Cycle and stop limits

- Maximum: **3 review/fix/test cycles per approved plan**. Cycle 1 is the initial review and test. Each corrective review/retest uses the next cycle.
- Stop earlier if the same finding or failure remains without new evidence, a new falsifiable hypothesis, or progress.
- A flaky test may be rerun once unchanged to check for transience. If it fails again, investigate once using new evidence; if no in-scope cause can be established, mark BLOCKED.
- Do not weaken assertions, delete tests, suppress findings, or expand scope to force PASS.
- A cycle limit is different from the Stop Hook continuation limit. The former limits review/fix/test attempts; the latter only limits automatic agent follow-up turns.
- If a required tool, test environment, credential, test account, or MCP connection is unavailable, mark BLOCKED. Do not mark the corresponding TODO complete.
- The Stop Hook has a maximum of five automatic follow-up turns. If TODOs remain after that limit, it marks the execution state BLOCKED. This is a hard safety ceiling, not an instruction to consume all five turns.

## Plan-state commands

The plan state is stored in `.cursor/runtime/active-plan.json`, which is ignored by Git. Do not commit runtime state.

| Command | Purpose |
|---|---|
| `activate --plan <path>` | Register an approved plan and mark T04 |
| `tick --id T05` | Mark one TODO complete in the plan file |
| `untick --id T05` | Reopen an item when later evidence invalidates it |
| `cycle-start --reason "..."` | Start the next bounded review/fix/test cycle |
| `cycle-finish --result PASS|FINDINGS|BLOCKED --summary "..."` | Record cycle result in state and plan |
| `status` | Inspect active execution state |
| `block --reason "..."` | Mark an active plan blocked |
| `complete` | Validate TODOs, last cycle, and evidence before completion |

The CLI updates the plan's workflow status and cycle table. Manually editing the checkboxes is discouraged; use the CLI so the state file and visible plan stay synchronized.

## Done

- [ ] Every implementation plan includes the required TODO, cycle log, and verification evidence sections.
- [ ] Approved plan registered after approval.
- [ ] Every completed item was ticked immediately.
- [ ] Both read-only reviewer agents ran after implementation and after each correction.
- [ ] No more than three review/fix/test cycles ran.
- [ ] Final tests correspond to the final diff.
- [ ] Final scope audit passed.
- [ ] Plan-state completion command succeeded, or the task is explicitly BLOCKED / NEEDS_DECISION.
