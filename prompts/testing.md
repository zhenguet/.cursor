# TESTING

## Trigger

Read this prompt when creating, changing, diagnosing, or reviewing tests.

Global risk, approval, scope, verification, and dependency routing live in `@.cursor/AGENTS.md`.

## Conditional dependencies

Load only when triggered:

- `review-multi-source-state.md` when tests cover multiple sources for the same logical field at an action boundary.
- `tdd` when the user explicitly requests test-first/TDD or the approved workflow is test-first.
- `browser-testing-with-devtools` when browser runtime evidence is needed: DOM, console, network, screenshots, accessibility tree, or UI interaction. Reuse an already configured Chrome DevTools MCP connection; do not install or configure it automatically.
- `accessibility-engineering` when the task explicitly audits or remediates WCAG/accessibility violations in an existing UI. Building UI still follows the frontend/design workflows.
- Do not reload the domain prompt, review baseline, or reference workflow if already in context.

## Test-design gate

Before writing a test, establish:

1. Expected observable behavior.
2. The regression or contract risk protected by the test.
3. The existing framework, fixture, naming, and assertion convention.
4. The smallest test level that proves the behavior.

If behavior is already established by production code, spec, existing tests, or peers, investigate first. Ask only when a product decision remains unresolved.

## Test levels

| Type | Use when |
|---|---|
| Unit | One function, class, hook, or component can prove the behavior at its boundary. |
| Integration | Multiple real modules or a real infrastructure boundary must interact. |
| E2E | A user journey or deployed/dedicated environment behavior is the contract. |

Prefer one test level per file unless repository convention mixes levels.

## Required evidence

Read only what is needed:

1. Production code and direct execution flow.
2. One or two same-level peer tests.
3. Shared fixtures/helpers/base classes actually used by those peers.
4. Existing coverage for the failure/contract path.

Use graphify (`graphify query` or MCP `query_graph`) when available for impacted shared/public behavior; otherwise read tests that cover the changed execution path directly.

## Test design

Cover only applicable, evidence-backed cases:

- expected behavior
- error/dependency failure
- boundary/empty input
- state transition
- permission/contract boundary
- multi-source absent / present-empty / present-value semantics when applicable
- **async secondary/derived state still pending when the user can trigger the action**
- **primary data present but derived state incomplete, stale, cancelled, or replaced by a newer request**
- near-valid input that a shallow validator/parser could incorrectly accept
- normalization boundaries such as trimming, internal whitespace, Unicode/full-width forms, case folding, repeated delimiters, or equivalent representations when applicable

For async or multi-source UI state, test the action boundary rather than only the eventual state update. The regression test must prove the user cannot submit an incomplete derived state, or that the action recomputes the authoritative value synchronously, according to the product contract.

For validators, parsers, formatters, and normalizers, partition tests into these classes when the domain supports them:

```text
obviously valid
obviously invalid
near-valid / deceptively invalid
boundary / empty
normalization or representation variants
```

Do not assume a happy-path plus one obviously-invalid case proves a format rule.

Do not turn every concrete bug value into a permanent test catalog entry when the same regression is already represented by a reusable scenario class. Prefer one representative case per distinct failure class and keep feature-specific examples in the feature's own regression tests when needed.

Rules:

- Test behavior and contracts, not private implementation details.
- Prefer one behavioral reason to fail per test.
- Reuse existing fixtures and mocking patterns.
- Keep tests deterministic, isolated, and explicit about time/randomness.
- External services belong in E2E/integration only when repository policy requires them.
- Add test infrastructure only when existing tools are insufficient.
- Mock-call assertions are valid only when the interaction itself is the contract.

## Stateful and competing-action regression tests

Use this section when the changed flow has a concrete state-conflict risk: in-progress work can be overwritten/discarded, competing actions can conflict over or invalidate the same resource while an operation is pending, or async completion can mutate state after a target/context change. Do not trigger a full scenario set merely because a function is async or changes one status field.

Derive test sequences from the single state/action matrix or concise transition note in the approved plan/risk contract; do not create a second state model. For each material invariant, add only the relevant regression case:

- Dirty/in-progress work on A followed by an action on B, refresh, or refetch; prove A is preserved or the explicit contract-defined discard/replacement occurs.
- A competing action while an operation is pending; inspect every exposed entry point and verify both its affordance/caller behavior and execution-boundary guard, including an observable rejection rather than an accidental silent no-op.
- A late, cancelled, or superseded async result after target/context changes; prove it cannot mutate a newer target, draft, request, or operation.
- Failure/cancellation during a transition; prove the prior valid state and in-progress work remain recoverable.
- Allowed/forbidden state transition and duplicate-operation behavior when those are part of the changed contract.

Prefer a real action sequence with user/system-observable assertions over tests of a guard helper alone. Choose the narrowest test level that proves the invariant. Respect documented idempotent/no-op semantics; do not invent product rules or test unrelated combinations. Frontend action contracts remain detailed in `ui-interaction-contract`; backend lifecycle/idempotency/concurrency details remain in `backend-state-transition` when their triggers apply.

## Integration-boundary regression tests

When a task changes or relies on a meaningful integration boundary, derive tests from the operation matrix in the cross-layer-contract skill and the approved plan. Use the protocol that actually exists; do not assume every project has HTTP endpoints or FE/BE applications.

Select applicable cases:

- The producer emits the expected input/message shape; fields or arguments outside an explicit allow-list are absent.
- Distinct operations use their own contract when their accepted inputs or semantics differ.
- Runtime parsing/validation accepts valid input and rejects malformed or disallowed input according to the declared contract.
- Omitted, null, empty, and default values behave differently only where the contract says they do.
- Collection changes follow the documented replace/append/merge/clear semantics.
- A change to one value preserves unrelated values owned by another actor or system, where that ownership distinction exists.
- An explicit ownership or assignment change uses the intended source/value, not an unrelated caller identity or fallback.
- A retry, replay, duplicate, delayed, or out-of-order delivery is safe where the boundary's delivery model makes it relevant.
- A context/scope change cannot cause data from one tenant, workspace, account, environment, or resource to affect another, where such scoping exists.
- Consumed or displayed data follows the documented system-of-record, cache, and freshness policy.
- Outputs, acknowledgements, persisted state, and observable results agree with the contract.

At each side of the boundary, test the actual implementation that exists: producer mapping/serialization, consumer parsing/runtime validation, downstream state changes, and error/retry handling. Compile-time types alone do not prove runtime validation.

Use frontend network assertions only when a frontend sends the operation. Use browser E2E only when a user-visible browser flow is part of the approved scope. For other projects, use the narrowest relevant integration, contract, CLI, file, service, or system test.

If the counterpart source or runtime is unavailable, test the approved in-scope side and mark counterpart alignment UNKNOWN; do not claim complete integration verification.

## End-to-end verification for frontend work

For frontend changes that affect runtime behavior, routes, user interactions, state, rendering, or API integration:

1. Run the relevant automated unit/integration checks first.
2. Run the affected user journey in the target application using the configured Chrome DevTools MCP (chrome-devtools).
3. Assert observable outcomes, not merely that the page loads: relevant UI state, navigation, persisted/mutated result, and request/response behavior.
4. Inspect browser console errors and relevant failed/unexpected network requests. Distinguish pre-existing unrelated noise from regressions introduced by the changed flow.
5. Re-run the E2E journey after the final code correction. The final green E2E result must correspond to the final diff.

E2E coverage should include the main success path and applicable failure/permission/boundary path from the approved Scope contract. Do not add unrelated journeys or turn the test into a broad exploratory QA campaign.

If Chrome DevTools MCP, the target environment, or required test data is unavailable, report BLOCKED with the exact missing dependency and checks already completed. Do not silently substitute a unit test or manual assumption for the required E2E result. Pure documentation, comment, and type-only changes that cannot alter runtime behavior do not require browser E2E; state why the gate does not apply.

## Autonomous test gate

Testing is part of the approved-plan execution lifecycle, not a separate user-triggered task. After both review passes have resolved all actionable IN-SCOPE findings, execute the planned test suite automatically. If a test exposes an IN-SCOPE defect, record the failure, correct it within the approved scope, re-run both review passes, and test again. Follow the maximum cycle count and no-progress stop conditions in prompts/autonomous-execution.md. Do not extend the loop by repeatedly rerunning unchanged commands.

For an approved plan, record actual verification results in the plan's `Verification Evidence` section and tick T09/T10 only after the corresponding checks pass. The plan-state `complete` command rejects missing reviewer verdicts, test results, frontend E2E status, or final scope audit. An E2E N/A entry MUST include a concrete reason showing why the change cannot affect runtime/UI behavior.

## Defect-prevention mapping

For each important implementation invariant, prefer a corresponding regression test when feasible:

```text
Invariant / counterexample
→ test level
→ test case
→ expected observable result
```

For asynchronous derived state, include the timing sequence in the mapping:

```text
primary data loaded → secondary lookup pending → user action
→ expected safe action behavior
```

Do not manufacture tests for behavior that has no evidence or contract.

## Output

Before test implementation:

```text
### Test design
Level: Unit | Integration | E2E
Protected risk: ...
Coverage:
- risk → test case
Assumptions: ...
```

For final reports, use the verification format in `AGENTS.md` and list remaining coverage gaps.

## Done

- [ ] Expected behavior and protected risk identified.
- [ ] Appropriate test level selected.
- [ ] Production path and peer tests inspected.
- [ ] Repository test conventions followed.
- [ ] Important applicable failure paths covered.
- [ ] Async derived-state/action-boundary races covered when applicable.
- [ ] Validators/parsers/normalizers include near-valid and normalization boundary cases when applicable.
- [ ] Assertions verify behavior rather than implementation details.
- [ ] Tests are deterministic and isolated.
- [ ] Frontend runtime/UI changes were tested through Chrome DevTools MCP E2E, or a concrete blocker / documented N/A reason is reported.
- [ ] The final required test suite passed after the last correction, or the task is explicitly BLOCKED.
- [ ] Tests executed or blocker + residual risk reported.
