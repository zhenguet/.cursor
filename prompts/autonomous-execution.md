# AUTONOMOUS EXECUTION

## Trigger

Load this workflow for every approved implementation plan, regardless of risk level. It owns the plan TODO structure, post-approval orchestration, cycle accounting, and Cursor stop-hook handoff.

Global scope, risk, approval, and completion policy lives in `AGENTS.md`. Review findings live in `review-output-baseline.md`; test design and E2E requirements live in `testing.md`. For behavior-changing stateful or asynchronous work, apply `state-control-flow.md` during implementation and both review passes.

## Existing plan discovery and reuse

This check is mandatory before creating or presenting another implementation plan:

1. Check the plan supplied by the user first. Then inspect `.cursor/runtime/active-plan.json` (when present) and search the target workspace's plan locations, including `.cursor/plans/` and `plans/`, using the exact issue/task ID, feature name, and requested scope.
2. Compare the plan's authoritative source and requirements with the current request. A matching task and scope means **reuse the existing plan file**. Do not create a second `*.plan.md`, clone the plan under another filename, or restart its checklist just to make a fresh plan.
3. Preserve every existing task-specific TODO and its checked state. If the plan lacks the standard `Agent Execution TODO`, `Review / Fix / Test Cycles`, or `Verification Evidence` blocks, add or reconcile those blocks **in the same file**; do not replace or discard existing task TODOs. Assign stable IDs to unnumbered actionable items when needed.
4. Follow the existing plan status:
   - `AWAITING_APPROVAL`: present/link the existing plan and wait for approval. Do not implement merely because TODOs exist.
   - `IN_PROGRESS` or otherwise approved: continue the first unchecked task-specific TODO in dependency order. Skip checked items; do not repeat completed work unless new evidence invalidates it (then reopen the relevant item and record why).
   - `BLOCKED`: inspect the recorded blocker and obtain the required evidence or decision first. Resume the same plan after the blocker is resolved; never create a duplicate to get around the block.
   - `COMPLETED`: report that the existing plan is complete. Create another plan only for a materially different scope explicitly requested by the user.
5. When runtime state already points to the matching active plan, inspect it with `node .cursor/scripts/plan-state.mjs status` and continue it. Do not call `activate` again; use the resume command only for a plan whose runtime state is BLOCKED.
6. Create a new plan only after confirming that no existing plan covers the current task and scope.

The existing plan's task TODOs are the implementation backlog. Execute them in their declared dependency order, mark each item immediately after it is actually complete, and keep the same plan file as the user-visible progress ledger.

## Plan requirements

Every implementation `*.plan.md` MUST include all sections below. The plan is the visible task ledger for both the user and the agent.

- Preserve task-specific requirements, file changes, dependencies, risks, assumptions, and out-of-scope observations above the execution ledger.
- Mark T01–T03 complete only after the corresponding preparation gates actually pass. T01 confirms the applicable source inventory and revisions; T02 confirms atomic requirement dispositions, bidirectional source↔TODO coverage, and the pre-approval Plan Completeness Review; T03 confirms the risk contract or a justified N/A for Quick/Trivial.
- Leave T04–T12 unchecked until the corresponding work is actually completed.
- Add task-specific items as T13, T14, ... when needed. Never mark an item complete in advance.
- After each item is completed, update its checkbox immediately with the plan-state command. Do not wait until the end to tick several items from memory.
- Keep the cycle log and verification evidence current. Do not replace an actual result with an expected result.

### Required plan block

Copy this block into every implementation plan, adapting only the status and task-specific items:

```markdown
**Workflow status:** AWAITING_APPROVAL

## Agent Execution TODO

- [x] [T01] Applicable authoritative sources, material linked artifacts, and their revisions are inventoried.
- [x] [T02] Atomic requirements have explicit dispositions; every in-scope requirement maps to TODOs and verification; every TODO maps back to a requirement or necessary enabling task; pre-approval Plan Completeness Review passed (or its unavailability is explicitly recorded).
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

1. **Implement:** make only changes mapped to approved requirement IDs. Immediately tick T05 when implementation and supporting tests are ready for review:

   ```powershell
   node .cursor/scripts/plan-state.mjs tick --id T05
   ```

2. **Start cycle 1:** before the initial review/test pass, run:

   ```powershell
   node .cursor/scripts/plan-state.mjs cycle-start --reason "Initial review and test"
   ```

   The state manager refuses to start a review cycle until T05 is checked.

3. **Pass A — Spec/scope:** invoke `spec-scope-reviewer` with a clean context. Supply authoritative source, approved plan, base commit, and full diff.
4. **Pass B — Defect/regression:** invoke `defect-regression-reviewer` in a separate clean context. Supply the same source, plan, base commit, full diff, and relevant test evidence. Do not supply the implementer's explanation or Pass A conclusion as a substitute for independent inspection.
5. Run both reviewers in parallel when the runtime supports parallel subagents. Both MUST remain read-only.
   - When the changed flow crosses a meaningful integration boundary, pass the approved operation matrix to both reviewers and route them through the cross-layer-contract skill. Pass A compares the expected contract with the actual producer and consumer/runtime validation where available. Pass B challenges relevant ownership/provenance, absent/null/empty semantics, state changes, retry/replay, context isolation, and stale asynchronous results according to the boundary's actual behavior.
6. Classify findings IN-SCOPE / OUT-OF-SCOPE / UNCERTAIN. Fix only proven IN-SCOPE findings. Revert unrequested changes introduced by this diff. Record pre-existing out-of-scope issues separately. Stop for a scope decision when classification is uncertain.
7. Run the required automated tests. For frontend runtime/UI changes, run the approved user journey through Chrome DevTools MCP and inspect UI state, console, and relevant network requests.
8. Update the plan's Verification Evidence with actual results from both reviewers, automated checks, and frontend E2E (or a justified N/A). Tick T06–T10 only when the matching review/test result passes and all in-scope findings are resolved.

9. **Run the final full-diff scope audit before finishing the cycle as PASS.** Confirm that the exact diff about to be completed contains only approved changes, that every behavior-changing hunk maps to an approved requirement or necessary test, and that no last-minute edit invalidated review/test evidence.
   - If it passes, update `Final diff scope audit: PASS` and tick T11.
   - If it finds an in-scope defect or test gap, do not tick T11 and do not mark the cycle PASS. Finish the cycle as `FINDINGS` when another cycle remains, correct the issue, then repeat both reviews, tests, and the final diff audit in the next cycle.
   - If the finding is uncertain or cannot be resolved safely, finish as `BLOCKED` and request the required decision.
   - If the diff contains an unrequested change, remove/revert that change within the approved scope, then re-run the affected review and verification before the cycle can pass.

10. Finish the current cycle:
   - Use `PASS` only when both reviewer fields are PASS, automated checks are PASS, frontend E2E is PASS or a justified N/A, all in-scope findings are resolved, and T11 final diff scope audit is PASS.
   - Use `FINDINGS` when an in-scope finding or test failure needs correction and another cycle is available.
   - Use `BLOCKED` when progress is unsafe or impossible.

   ```powershell
   node .cursor/scripts/plan-state.mjs cycle-finish --result PASS --summary "Both reviewers, required tests, and final diff scope audit passed"
   ```

11. If the cycle result is FINDINGS, correct only in-scope findings, then start the next cycle. A new cycle includes correction, two fresh-context review passes, retesting, and a fresh final diff audit:

    ```powershell
    node .cursor/scripts/plan-state.mjs cycle-start --reason "Fix findings from cycle 1; re-review, retest, and re-audit"
    ```

12. Repeat until PASS, a no-progress stop, a decision gate, or the hard three-cycle limit. Never start cycle 4. If cycle 3 ends with FINDINGS, run `block --reason "..."` and report BLOCKED; do not claim completion.

13. After a cycle passes, make no further implementation changes. Complete final evidence and report, tick T12, then run:

    ```powershell
    node .cursor/scripts/plan-state.mjs complete
    ```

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
