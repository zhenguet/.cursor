# PROJECT INIT — Split FE / BE

## Trigger

Use when a new project must be initialized as two independently runnable applications: a frontend and a backend.

## Role

This is the **FE/BE orchestration workflow**. It owns the boundary and execution order; the focused FE, BE, and API-contract prompts own their respective details.

When the initialization request includes a defined product/feature outcome, load `requirement-traceability.md` before creating the work-unit matrix. Keep the product requirement ledger independent from the FE/BE ownership split: map each requirement to applicable local tasks and external dependencies rather than dropping it at the repository boundary. For architecture decisions that are still unknown in a new project, record UNKNOWN instead of inventing product requirements.

Read only the child prompts needed for the current initialization:

- `project-init-fe.md` when the FE application is being initialized.
- `project-init-be.md` when the BE application is being initialized.
- `project-init-contract.md` only when concrete FE↔BE API operations or contract semantics are being defined in this run. It is not required merely to scaffold two independently runnable applications.

Do not bulk-load every project-init prompt when the current run does not require it.

## Prompt budget

This orchestrator and its directly selected child workflows form one initialization workflow family. Keep the active set minimal:

- FE foundation only → this file + `project-init-fe.md`
- BE foundation only → this file + `project-init-be.md`
- FE + BE foundation → this file + both child foundation prompts
- FE/BE API operation design → add `project-init-contract.md` only for that contract-design step, then carry forward the resulting contract summary instead of re-reading the prompt

Do not load the API contract prompt solely because the repository has both FE and BE directories.

## Required execution order

```text
Scope
→ repository and ownership boundaries
→ independent FE and BE foundations (in parallel when safe)
→ operation contract for each concrete integration
→ local implementation against approved contract / isolated adapter
→ counterpart integration
→ end-to-end verification
→ rollout and release checks
```

Do not start behavior that depends on unresolved cross-layer semantics. This does not prohibit independent FE or BE work.

### Dependency-aware execution

Before choosing the order, create a work-unit matrix:

| Work unit | Owner | Status | Can start now | Dependency | Integrated completion condition |
|---|---|---|---|---|---|
| UI shell, layout, local form state | FE | INDEPENDENT_NOW when requirements are clear | Yes | Approved UI requirements | FE tests / UI validation |
| API-facing adapter or fixture-backed interaction | FE | ADAPTER_OR_MOCK when interface is known or isolated | Yes, within the approved temporary boundary | Real API operation | Replace/verify adapter against real API |
| Business operation, persistence, authorization | BE | Independent or dependency-bound according to domain rules | Only when requirements are established | Data/schema/service dependencies | BE tests and contract validation |
| Real FE↔BE round-trip | FE + BE | DEPENDENCY_REQUIRED until both sides exist | No | Approved operation + both implementations | Runtime request/response and persisted result |
| Release / migration | Owning repo(s) | Depends on rollout safety | Per migration/compatibility plan | Required deployments and migration order | Production-safe rollout evidence |

Use only rows applicable to the project. Do not assume every application needs the same architecture or deployment model.

When FE can proceed first:
- complete UI structure, visible states, local validation, interaction scaffolding, and tests that do not require unresolved BE semantics;
- isolate temporary fixtures/mocks behind the existing API/client adapter pattern or an explicitly approved seam;
- do not invent endpoint paths, payload fields, enum values, authorization decisions, error codes, or persistence behavior;
- mark real API connection, persistence round-trip, and cross-layer E2E as pending dependencies;
- report FE-local completion separately from integrated feature completion.

When the API contract is unresolved, record the exact decision needed. A temporary mock is not an approved contract.

The complete cross-repository dependency workflow and reporting matrix lives in `cross-repo-changes.md`; load it when work spans repos/services or has a phased integration dependency.

## Repository topology

Preferred monorepo shape:

```text
project/
├── frontend/
├── backend/
├── contracts/          # API/schema only; no business implementation
├── infrastructure/     # only when required
└── docs/
```

Separate repositories when organizational or deployment requirements justify them:

```text
project-frontend/
project-backend/
project-contracts/      # optional
```

Do not create `shared/` merely to avoid a small amount of duplication. Shared code requires explicit ownership and versioning.

## Ownership boundary

### Frontend owns

- presentation
- routing
- client state
- user interaction
- API consumption
- accessibility
- browser concerns

### Backend owns

- authentication/authorization enforcement
- business rules
- domain state
- persistence
- transactions
- server-side validation
- async processing
- external integrations

### Contract owns

- request/response shape
- field types and nullability
- enums/statuses
- error representation
- pagination/filter/sort semantics
- compatibility/versioning rules

The contract contains interface semantics, not implementation-specific business logic.

## Prohibited shortcuts

- FE directly accessing DB
- BE owning UI/presentation concerns
- FE and BE defining contradictory API contracts
- copying persistence/domain models into FE without an explicit mapping decision
- creating shared packages solely to remove small duplication
- starting cross-layer implementation while required contract decisions remain unresolved

## Integration verification

When both sides are initialized, verify:

```text
FE starts independently
BE starts independently
FE request matches API contract when an API operation exists
BE validates request according to contract when an API operation exists
BE performs the intended business operation when an API operation exists
BE returns contract-compliant success/error when an API operation exists
FE maps response to the expected UI state when an API operation exists
```

Where async behavior exists, additionally verify completion semantics, retry/duplicate behavior, and user-visible pending/failure states.

## Output

```text
## Split FE/BE Initialization

Repository topology: monorepo / separate repos
Frontend foundation: PASS/FAIL/UNKNOWN
Backend foundation: PASS/FAIL/UNKNOWN
API contract: PASS/FAIL/UNKNOWN/N/A
Auth boundary: ...
Persistence boundary: ...
Async boundary: ...
Local development: ...
CI/CD: ...
End-to-end verification: PASS/FAIL/UNKNOWN
Unknowns / assumptions: ...
```

Do not declare the split complete until every initialized application passes its own checks and every in-scope FE/BE boundary has been verified.
