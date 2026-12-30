# REVIEW OUTPUT BASELINE

Use this baseline for all review/audit prompts unless a prompt explicitly overrides a section.

Output order, finding bar, severity model, and invariant falsification live **only** here. Specialized review prompts add task-specific passes and must not restate these sections.

`AGENTS.md` owns global scope, risk classification, approval, safety, data/Git permissions, stop conditions, and risk-matched verification. `autonomous-execution.md` owns approved-plan TODOs, review/fix/test cycle limits, plan-state transitions, and completion. `context-management.md` owns graph/context discovery details. This baseline owns review findings, severity, output order, and invariant-falsification protocol.

---

## Core review order (mandatory)

1. Findings first, sorted by severity (Critical -> High -> Medium -> Low, or `P0` -> `P3` when connector parity is active).
2. Open questions / assumptions / unknowns affecting confidence.
3. Task-specific evidence and coverage sections.
4. Verification evidence and verdict or final assessment.
5. Change summary as the final, secondary section.

Do not start with broad summary before findings.
If no findings, state that explicitly and include residual risk/test gaps.

## Scope adherence and mandatory review passes

Every implementation review under an approved plan MUST use two independent, read-only reviewer subagents against the complete diff:

1. `.cursor/agents/spec-scope-reviewer.md` — Pass A, spec and scope fidelity.
2. `.cursor/agents/defect-regression-reviewer.md` — Pass B, defect and regression challenge.

Run them in parallel when the runtime supports parallel subagents. Each reviewer MUST receive a clean context containing the authoritative source, approved plan, base ref, complete diff, and relevant verification evidence. Do not provide the implementer's narrative, hypotheses, or the other reviewer's findings as a substitute for independent inspection.

The parent implementation agent owns all edits and fixes. Reviewer subagents are read-only and MUST NOT modify code, tests, configuration, or the plan.

After every correction, invoke both reviewers again with a fresh context and the updated complete diff. Do not reuse a prior PASS after the diff changes.

If the runtime cannot provide isolated read-only reviewer agents, do not label a same-context self-review as independent. For Standard/High or explicitly approved-plan work, report BLOCKED / independent review unavailable rather than marking the reviewer TODO PASS.

### Pass A — Spec and scope fidelity

1. Re-read the authoritative task/spec/bug report and the approved Scope contract.
2. Map every requirement ID to implementation and verification evidence; mark PASS / PARTIAL / MISSING.
3. Map every behavior-changing diff hunk to an approved requirement ID or a necessary supporting test.
4. Identify unrequested behavior, unrelated cleanup/refactoring, extra UI/API/schema behavior, and changes justified only by a preferred pattern.
5. Classify each observation as IN-SCOPE or OUT-OF-SCOPE. Report out-of-scope changes separately; do not silently approve them.

### Pass B — Defect and regression challenge

1. Independently re-read the changed execution paths rather than relying only on the implementation summary or Pass A notes.
2. Trace changed behavior from trigger/caller through transformations and consumers to the observable terminal result.
3. Challenge applicable negative, boundary, error, permission, async/race, state, data, compatibility, and regression cases.
4. Inspect affected callers/consumers and existing tests where shared assumptions or public boundaries changed.
5. Report only evidence-backed findings with a concrete failure mechanism and reproducible path or falsifiable counterexample.

A review finding MUST include its scope classification:

- IN-SCOPE: violates an approved requirement, its necessary invariant, or a required regression condition in the changed flow. It must be fixed before completion.
- OUT-OF-SCOPE: a pre-existing issue not required by the plan. Record it separately; do not fix it. If the current diff introduced an unrequested change, revert/remove that change as scope cleanup before completion—do not add new behavior to address it.
- UNCERTAIN: scope relationship or evidence is unresolved. Do not edit until the relationship is established; request a decision if it would expand scope.

A finding does not become IN-SCOPE merely because it is in a changed file or is easy to fix. A finding does not become OUT-OF-SCOPE merely because its exact line was not listed in the plan when it directly violates an approved behavior or invariant.

For plan-based reviews, include this separate section after the findings and before verification:

```text
## Out-of-Scope Observations

- Type: Bug | Tech debt | Enhancement | Unrequested diff change
- Location:
- Evidence:
- Why it is outside the approved plan:
- Action: separate task | remove unrequested diff change | decision required
```

Do not mix these observations into actionable in-scope findings.

After any fix, rerun both review passes against the updated diff. The bounded correction-loop limit, cycle accounting, plan-state transitions, and no-progress stop conditions are owned by `autonomous-execution.md`, under the global approval/risk policy in `AGENTS.md`. Review MUST report the current cycle number and must not independently extend that limit.

## Finding bar

A finding requires a concrete negative consequence (wrong behavior, regression, contract break, security/data risk, or maintainability failure with clear impact).

Do not produce a finding solely because a preferred pattern was not used.

Style, preference, or alternative-architecture notes belong in residual observations only when they do not meet the finding bar.

## Severity model

Default scale:

| Severity | Meaning |
|----------|---------|
| Critical | Release blocker: data loss, security failure, outage, or crash |
| High | Clear correctness or contract bug in a core flow; fix before merge/release |
| Medium | Real defect with bounded impact or a workaround; should fix |
| Low | Minor valid risk; can defer |

When `codex-connector-review.md` is active, use `P0`–`P3` mapped 1:1 to Critical–Low.

## Invariant falsification

For every high-risk change or flow:

1. State one must-hold invariant (contract, state, ordering, or data semantics).
2. Attempt at least one concrete counterexample: adversarial input, timing sequence, or dependency failure.
3. Record the result — Holds, Violated, or Unknown — with evidence.

For UI flows that load primary data and then asynchronously derive or enrich action-relevant state, explicitly challenge this timing sequence:

```text
primary data loaded → derived state pending → user action
```

The action must not consume incomplete derived state. Acceptable safe contracts are product-dependent: block/disable the action, wait for the lookup, or recompute the authoritative value at action time.

For concurrent requests, also challenge:

```text
request A starts → request B starts → B completes → A completes late
```

A late result must not overwrite the current request's authoritative state unless the contract explicitly permits it.

A finding derived from this protocol must name the invariant and the counterexample.

## State-transition and in-progress work invariants

This protocol applies across UI, API, CLI, background jobs, services, and persistence whenever a change touches mutable or in-progress work, a multi-step lifecycle, asynchronous operations, or competing actions on one resource/work item. Keep the analysis proportional to the affected flow; mark it N/A with a reason when none of these conditions apply.

For every applicable flow, independently reconstruct a focused state/action matrix from the actual implementation and the authoritative contract:

| Current state | Exposed competing action | Guard / precondition | Expected transition | Observable terminal result |
|---|---|---|---|---|
| Each relevant stable, dirty, pending, failed, or terminal state | Every applicable action that can change, replace, cancel, submit, or conflict with the same work item | UI/control guard and execution-boundary guard | Allowed transition or explicit rejection | Completed result, disabled/unavailable action, or clear recoverable feedback |

Challenge these invariants:

1. **In-progress work preservation:** unsaved drafts and other user/system work-in-progress remain intact across target switches, refresh/refetch, retries, rerenders, and unrelated actions unless the contract explicitly defines a save, discard, or replacement transition. A new target's data must not silently replace another target's dirty state.
2. **Competing-action exclusion:** actions that cannot safely overlap are rejected consistently at every exposed entry path and at the execution boundary. Inspect alternate buttons, menus, shortcuts, callbacks, callers, and confirmation handlers where present; checking only the primary control is insufficient.
3. **Guard/affordance agreement:** a control is disabled/unavailable when its action is forbidden, or the execution path returns clear, recoverable feedback. An action that remains exposed but reaches a silent early return/no-op is a defect when the user reasonably expects it to execute.
4. **Target and request identity:** pending work and its completion remain bound to the resource, operation, and context that started it. A late, cancelled, or superseded result cannot mutate a newer target, draft, or operation unless the contract explicitly permits it.
5. **Safe transition boundary:** stage fetched/replacement state separately and apply it only after all preconditions succeed. Failure or cancellation must not leave the active work item partially replaced or in an impossible state.

At minimum, attempt the applicable counterexamples rather than only reading the happy path:

- Make work item A dirty/in-progress, then invoke an action that opens, selects, reloads, or begins work on item B. Verify A is preserved or that the documented discard/confirmation transition occurs.
- Start an asynchronous operation, then change target/context or invoke another action before it completes. Verify the completion affects only its original valid target and cannot overwrite newer work.
- While an item is dirty or an operation is pending, invoke each relevant competing action through the entry paths that remain exposed. Verify the operation is either safely blocked or has a defined concurrent behavior.
- Trigger an action whose handler has a state guard. Verify the UI accurately represents that guard and rejection is not a silent no-op.
- Force failure/cancellation after a transition begins. Verify the previous valid state and user work remain recoverable.

For every violated invariant, report the concrete sequence, the mismatched state/guard, the affected work item, and the observable impact. Map the critical scenarios to regression tests when feasible; a checklist category without a concrete counterexample is not evidence.

## End-to-end flow and semantic contract review

For every changed behavior that crosses a function, component, state, route, API, persistence, file, queue, or external-service boundary, verify the complete semantic flow:

```
trigger / caller
→ handler / entry point
→ arguments
→ transformations / mapping / normalization
→ destination / consumer
→ required contract
→ observable result / terminal behavior
```

Do not stop at type compatibility or syntactic correctness. The purpose is to detect cases where every individual step appears valid but the combined flow is wrong.

### Mandatory checks

1. **Required-context propagation**
   - Identify every value the downstream operation requires to behave correctly.
   - Verify those values originate from the correct source and survive every transformation/boundary.
   - A destination being reachable is not sufficient if it cannot operate with the generated state.

2. **Semantic identity preservation**
   - Distinct entities, action modes, document/resource types, scopes, variants, or user intents must remain distinguishable through the flow.
   - Challenge accidental collapse where different inputs produce the same downstream operation, request, resource, or result.
   - If two inputs intentionally converge, verify that equivalence is explicit and safe.

3. **Input consumption**
   - Every behavior-significant argument passed into a handler, mapper, callback, route, API, or service must either affect the intended behavior or be proven intentionally irrelevant.
   - Treat ignored, renamed-away, hard-coded, defaulted, or overwritten inputs as review targets.

4. **Destination/consumer contract**
   - Read the actual consumer, not only the caller.
   - Verify required parameters, preconditions, state, permissions, and expected data shape at the destination.
   - For routes/navigation, inspect what the destination actually requires.
   - For APIs/services, inspect what the implementation actually uses, not only the schema/type.

5. **Terminal behavior**
   - A visible action must reach its advertised outcome: correct screen, mutation, file/resource, state change, or explicit supported result.
   - A handler that only shows an error, returns early, no-ops, or reaches an unsupported path is not an implemented action unless the UI explicitly represents that state.
   - Verify loading, success, failure, and cancellation behavior where applicable.

6. **Round-trip / reversibility where applicable**
   - For upload/download, encode/decode, create/read, serialize/deserialize, route/restore, or similar paired flows, verify that the output corresponds to the same semantic object/resource that entered the flow.
   - Challenge cases where metadata or identity is lost between the two directions.

7. **Cross-boundary cardinality and selection**
   - Verify that the selected entity, resource, row, document, or scope remains the same after mapping/filtering/pagination/lookup.
   - Challenge empty, multiple-match, duplicate, stale, and missing-target cases where applicable.

8. **State preconditions**
   - Verify that the downstream operation's required state is actually established before the action executes.
   - Challenge action timing when required derived, fetched, or persisted state is incomplete or stale.


9. **Query / result-set consistency**
   - Treat one logical search/filter condition as a shared predicate across every affected result surface.
   - Verify that content, total/count, page count, ordering, and exports/CSV/downloads represent the same semantic dataset.
   - Challenge client-side filtering after server-side pagination when totals/page counts remain unfiltered.
   - Challenge list vs export/summary paths that consume the same search state with different predicates.

### Generic counterexample families

For each applicable flow, attempt at least one counterexample from the relevant classes:

- required downstream value omitted
- required value replaced by a default or stale value
- caller passes a value that the handler ignores
- two semantically different actions collapse into one downstream operation
- destination receives syntactically valid but semantically incomplete state
- UI advertises an action whose terminal operation is unavailable or unreachable
- selected entity changes during mapping/filtering/pagination
- paired operation acts on a different resource than the one displayed/selected
- intermediate transformation silently drops or rewrites business-significant meaning
- action executes before required secondary state is ready
- filter is applied after pagination while count/page count remain unfiltered
- list and export/summary paths apply different predicates for the same search state

These are reusable failure classes. Do not encode feature-specific field names, ticket numbers, or one-off bug examples into the global prompt.

A flow is not considered fully reviewed merely because its types compile, its handler exists, or its immediate API call succeeds.

### Finding rule

When a flow violates one of these checks, report the concrete broken invariant and the smallest safe fix direction. Do not report the category alone.

## Validation and parsing review

Whenever a change adds or modifies a validator, parser, formatter, sanitizer, normalization rule, or user-input acceptance condition, review the **decision boundary**, not only the obvious happy path.

At minimum, consider applicable partitions:

```text
obviously valid
obviously invalid
near-valid false positive
empty / boundary
normalization / representation variant
```

Explicitly try at least one value that a shallow implementation could incorrectly accept. Examples include:

- internal whitespace in a token that allows only non-whitespace characters
- repeated, leading, or trailing separators
- just-inside vs just-outside numeric or length limits
- Unicode/full-width characters in an ASCII-only field
- case variants when comparison is normalized
- visually similar but semantically different characters

These are reusable **failure classes**, not a requirement to maintain a catalog of individual bug values in the general review prompt.

A validation change is not considered thoroughly reviewed merely because unit tests cover one valid value and one obviously invalid value.

## Evidence minimum

Each finding must include:

- Location (file + symbol/line or flow boundary).
- Concrete failure mechanism.
- Impact scope.
- Smallest safe fix direction.

If evidence is missing, mark the conclusion as unknown rather than asserting pass/fail.

## Verification minimum

Match verification to the risk introduced (see `AGENTS.md` risk → verification table), not merely the files changed.

- Report which checks were run (lint/type/test/build/runtime as applicable) and results.
- If checks are skipped: state reason + residual risk.

For validation/parser changes, include the relevant boundary/partition tests or state the missing coverage explicitly.

For async derived-state changes, include action-boundary timing coverage or state the missing race coverage explicitly.

## Common review checklist

- [ ] High-risk changed flows were traced end-to-end from trigger/caller to terminal behavior
- [ ] Required downstream context is propagated through every boundary
- [ ] Semantic identity is preserved; distinct intents/resources do not collapse accidentally
- [ ] Behavior-significant inputs are consumed or intentionally proven irrelevant
- [ ] Destination/consumer preconditions and contracts were inspected
- [ ] User-visible actions reach their advertised terminal behavior
- [ ] Paired/round-trip flows preserve the same semantic resource when applicable
- [ ] Query/filter semantics remain consistent across result content, pagination, counts, ordering, and exports/summaries when applicable

- [ ] Both Spec/Scope and Defect/Regression review passes completed against the full diff.
- [ ] Every changed behavior hunk maps to an approved requirement or necessary supporting test.
- [ ] Findings are explicitly classified IN-SCOPE / OUT-OF-SCOPE / UNCERTAIN.
- [ ] Out-of-scope observations are reported separately and were not silently fixed.
- [ ] Findings are evidence-based and severity-ordered
- [ ] No style-only findings without concrete negative consequence
- [ ] Unknowns/assumptions are explicitly listed
- [ ] Verification evidence is included (or skip reasons + risk)
- [ ] High-risk timing/state flows challenge incomplete async derived state and stale late results when applicable
- [ ] Validation/parser changes include near-valid and boundary analysis when applicable
- [ ] Change summary is present and secondary
