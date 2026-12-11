# Cross-repository / cross-service changes

## Trigger

Use this workflow when one requested behavior crosses repository, service, independently deployed application, shared package, schema, or data-ownership boundaries.

Examples:
- A producer and one or more consumers must change together.
- A public API, event, file format, database schema, shared type, or package contract changes.
- Work is intentionally split into FE-first / BE-later phases.
- A dependency task controls when end-to-end behavior can be considered complete.

Do not use it for a change fully contained within one cohesive boundary merely because that repository deploys as a separate service.

Global risk, approval, scope, Git, and verification policy remains in `AGENTS.md`. Before creating a per-repository plan or work-unit matrix, load `requirement-traceability.md`: inventory the relevant source artifacts, keep requirement IDs stable across repositories, and map every in-scope requirement to local TODOs and verification. The operation-level semantics are owned by `project-init-contract.md` / `cross-layer-contract`.

An external owner or repository is a dependency classification, not a reason to drop the end-to-end requirement. Preserve one source requirement ledger, then split its implementation into local work units and explicit dependency gates.

## Required classification: what can proceed now?

Do not classify the entire task as simply "blocked" because one repository or dependency is unavailable. Decompose it into independently verifiable work units and assign each one one of these statuses:

| Status | Meaning | Agent action |
|---|---|---|
| `INDEPENDENT_NOW` | The work can be completed from the approved requirements without the unavailable dependency. | Implement and verify now. |
| `ADAPTER_OR_MOCK` | The local work can proceed against an approved interface or a clearly isolated temporary adapter/mock. | Implement the boundary and mark integration pending. |
| `CONTRACT_DECISION_REQUIRED` | A product/API semantic choice is unresolved and would change behavior or compatibility. | Do not invent it; request the specific decision. |
| `DEPENDENCY_REQUIRED` | The work cannot be implemented or verified safely until another task, schema, migration, service, or environment is available. | Record the exact dependency and stop only this work unit. |

A task may contain more than one status. Keep executable work moving without representing a partial implementation as end-to-end complete.

## Work-unit and dependency matrix

Before implementation, record:

| Work unit | Owning repo/service | Status | Can proceed now | Required dependency | Integration/acceptance condition |
|---|---|---|---|---|---|
| ... | ... | ... | ... | ... | ... |

For each dependency, identify:
- task/repository/service and responsible owner when known
- exact artifact or behavior required (API operation, schema, migration, endpoint, deployment, credential, test data)
- whether the dependency blocks implementation, integration, runtime verification, release, or only final completion
- expected sequence and compatibility window
- evidence that will show the dependency is complete

Do not say "wait for BE" or "wait for FE" without identifying what specifically cannot proceed.

## FE-first / one-sided implementation

When frontend work can proceed before a backend or another service is ready:

1. Implement the approved UI structure, interaction states, local presentation logic, and repository-level tests that do not depend on unresolved server semantics.
2. Use an existing API client abstraction, injected adapter, fixture, or temporary mock only when the repository already supports it or the plan explicitly approves it.
3. Keep provisional integration isolated. Do not spread guessed request fields, enum values, error codes, persistence semantics, or endpoint assumptions through components.
4. Record the expected operation contract or mark unresolved fields/semantics `UNKNOWN`. Do not treat a mock as proof that the real producer/consumer is aligned.
5. Keep API connection, real persistence round-trip, permission behavior, and browser/network E2E in the dependency matrix when they require the unavailable side.
6. Report two states separately:
   - **Local work:** implemented and verified within the current repository.
   - **Integrated completion:** pending until the real counterpart and required end-to-end checks pass.

The same rule applies in reverse when backend work can safely proceed against an approved contract before the consumer is ready.

A partial local implementation is allowed only when it does not introduce an unsafe public contract, irreversible side effect, data migration dependency, or misleading production behavior.

## Source of truth and contract ownership

1. Identify the owner of each contract/value; do not assume the backend is always the source of truth.
2. Identify all consumers that are actually in scope and accessible in this session.
3. For each distinct operation, use the actual protocol: REST method + route + relevant version/parameters, GraphQL operation, RPC method, event/message, file/CLI format, persistence adapter, or module interface.
4. Prefer backward-compatible rollout when permitted: additive producer support, compatible consumer rollout, migration/backfill, then removal only after consumers are verified.
5. Do not combine operations with different allowed inputs or semantics into one guessed contract.
6. Distinguish caller/actor from data subject/owner/assignee when the domain does.
7. Keep one approved contract definition. Runtime implementation, generated types, and mocks are evidence to compare against it, not replacements for it.

## Workflow

1. Resolve the repositories/services and identify the requested user-visible behavior.
2. Build the work-unit/dependency matrix above.
3. Identify the source of truth and the owner of every interface/data field.
4. Inspect each accessible producer, consumer, contract, schema, and relevant tests.
5. Classify contract changes as additive/backward-compatible, compatibility-sensitive, or breaking.
6. Create a per-repository plan with files, requirement IDs, tests, dependency owners, and required ship order.
7. Implement every `INDEPENDENT_NOW` work unit and approved `ADAPTER_OR_MOCK` work unit.
8. Integrate only when the required counterpart is available and the contract is approved.
9. Verify each edited repository locally, then verify cross-boundary behavior and rollout compatibility.
10. Report local completion, integration status, release status, and unresolved dependencies separately.

## Breaking changes and stop conditions

A breaking change includes removing/renaming a field, changing its type or meaning, tightening accepted input, changing authorization/ownership semantics, or changing persistence/update behavior in a way that existing consumers may not tolerate.

Stop before shipping an incompatible boundary when:
- a required contract decision is unresolved;
- an affected consumer cannot be inspected and compatibility cannot be established;
- a migration or rollout sequence could cause data loss, rejected traffic, or inconsistent reads/writes;
- the approved plan does not authorize the proposed compatibility strategy.

Do not stop independent UI or adapter work merely because a breaking integration change is pending, provided that work does not assume or ship the unresolved contract.

If the dependency is unavailable, state whether it blocks implementation, integration, release, or only final acceptance. Do not downgrade an actual release blocker into a residual-risk note.

## Verification

For each edited repository:
- run its applicable tests, typecheck/build/lint, and repository-specific checks;
- distinguish checks run locally from checks inferred from another repo;
- record unavailable environments and test data.

For each meaningful boundary, compare:

```text
approved contract
↔ producer / caller
↔ transport / schema / migration
↔ consumer / runtime validation
↔ persisted state / observable terminal result
```

Verify applicable:
- field names, types, nullability, enums, defaults, and allowed input
- absent/null/empty/clear/replace semantics
- identity and data ownership
- permissions and context isolation
- retries, duplicates, ordering, idempotency, and transaction timing
- compatibility during rollout and migration
- user-visible pending, success, failure, and retry behavior

If the counterpart is not available, mark alignment `UNKNOWN`; do not claim complete integration verification.

## Output

```text
## Cross-repository impact

| Work unit | Repo/service | Status | Local result | Dependency | Completion condition |
|---|---|---|---|---|---|
| ... | ... | INDEPENDENT_NOW / ADAPTER_OR_MOCK / CONTRACT_DECISION_REQUIRED / DEPENDENCY_REQUIRED | ... | ... | ... |

Source of truth / contract owner:
Affected consumers:
Compatibility class: ADDITIVE / COMPATIBILITY-SENSITIVE / BREAKING / UNKNOWN
Required ship order:
Can proceed now:
Blocked work units:
Local verification:
Integration verification:
Release status:
Follow-up owner / task:
```

Do not report the entire feature as completed while an in-scope integration or acceptance dependency remains unresolved.