---
name: cross-layer-contract
description: Audit contracts crossing frontend, API, backend, persistence, asynchronous processing, and external systems. Mandatory for server-backed FE/API integration and public API compatibility work, including tasks scoped to only one side.
---

# Cross-Layer Contract Validation

Validate the expected contract and the observed implementation separately. The goal is to prove that every layer agrees on the same operation, payload, data ownership, state transition, and user-visible result.

## Trigger and ownership

Load this skill when any of the following applies:

- Frontend code calls or consumes a server-backed API.
- A request/response type, API client, payload builder, mapper, endpoint, DTO, runtime validator, or public response shape changes.
- A server-backed mutation, approval, persistence flow, or retry/resubmit flow changes.
- A feature or bug spans FE, API, BE, persistence, or an asynchronous boundary.
- A review needs to establish whether FE and BE actually implement the same contract.

This skill applies even when the requested repository scope is FE-only or BE-only. Inspect the other side when its source is available. When it is not available, mark that side UNKNOWN; do not silently treat the contract as verified.

Ownership:
- AGENTS.md owns global scope, approval, risk, and Git authorization.
- reference-crosscheck.md owns the pre-implementation evidence gate and plan structure.
- project-init-contract.md owns designing a new FE/BE contract.
- This skill owns the detailed cross-layer audit and per-operation evidence matrix.
- testing.md owns test execution and frontend E2E requirements.

Do not duplicate this procedure in domain prompts. They should route here when the trigger matches.

## 1. Separate expected contract from observed implementation

Never collapse these into one source.

### Expected behavior sources

Read the applicable sources, in this order:

1. Current user request, approved Jira/issue, acceptance criteria, and approved plan for requested scope.
2. Feature/business-flow specification and UI interaction specification for user-visible behavior.
3. Endpoint-specific API design and shared API conventions for protocol semantics.
4. Existing tests as supporting evidence of intended compatibility, not as authority over an explicit current requirement.

Record file paths, links, revision/commit, and relevant sections. When sources disagree, keep each claim separate and report the conflict.

### Observed frontend sources

Inspect the actual execution path:

- UI action and the state used at action time.
- API client method, HTTP method, route, path/query parameters, and headers.
- Request type, payload builder, serializer, and any spread/merge/default logic.
- Response DTO/type, mapper, cache/query update, and user-visible result.
- Error handling for validation, authorization, conflict, and retry cases.
- Relevant tests and, when available, real network request/response evidence.

### Observed backend sources

Inspect the implementation that accepts and processes the request:

- Controller/router method and actual route binding.
- Body/query/path DTO or schema used by that exact operation.
- Runtime validation configuration, including whitelist and rejection of unknown properties, nested validation, transformation, and null handling.
- Controller-to-service mapping and service behavior.
- Response DTO/mapper and actual returned values.
- Error mapping, authorization, and state checks.
- Relevant backend tests and runtime evidence.

Swagger/OpenAPI output, TypeScript types, comments, or a sibling endpoint are useful evidence but MUST NOT substitute for the runtime DTO/validator and service path when those sources are available.

## 2. Build one contract record per operation

Treat each distinct HTTP operation as a separate contract. The operation identity is method + route + relevant resource/context. The same route with PUT and POST is not one shared request contract. Preview and submit are separate operations even when their payloads overlap.

Do not create one union payload or one matrix row for multiple operations merely because they share a screen, component, API client, or TypeScript interface.

For every applicable operation, record:

| Contract dimension | Required evidence |
|---|---|
| Operation | Method, route, path/query parameters, selected resource/site, and operation purpose |
| Headers/auth | Required headers, selected role/permission, and authorization scope |
| Request allow-list | Every permitted field, type, required/optional, nullable, enum, and validation constraint |
| Excluded fields | Fields that MUST NOT be sent to this operation and the reason/evidence |
| Omitted/null/empty semantics | Meaning of omitted key, explicit null, empty string, empty array, and default |
| Collection semantics | Whether an array is a full replacement, append, merge, clear, or no-op |
| Frontend implementation | Exact request builder/client method and the source of each value |
| Backend implementation | Exact DTO/schema and runtime validator, controller binding, and service consumer |
| Response | Fields, null/empty behavior, mapper, and user-visible consumption |
| Errors/state | Error status/code, retryability, preconditions, state transition, and post-mutation result |

The request field list is an exhaustive allow-list for that operation. An optional field is still an allowed field; it is not permission to send arbitrary form state. Document excluded fields separately and keep them out of the operation's payload.

For example, do not assume a temporary-save PUT body is interchangeable with a preview or submit body. Give each method its own request contract and payload builder or an explicitly operation-aware builder that proves it emits only that operation's allow-list.

For partial writes, explicitly establish the semantics of omitted, null, empty string, and empty collection. Do not infer PATCH semantics from a PUT implementation or assume that omitted fields clear existing data. Check whether arrays replace the entire collection.

## 3. Trace data provenance and identity ownership

For every business-significant request field, identify:

- Source of truth: persisted record, authenticated actor, selected context, editable form input, server-derived value, or external system.
- Who or what the field represents: current actor, assigned person, record owner, approver, selected site/resource, or another domain identity.
- Whether an ordinary edit may change it.
- What event explicitly authorizes a change.
- What omission/null/empty means to the backend.

Do not conflate the authenticated actor with the person or resource represented by the record. The logged-in user's ID is not automatically the correct ID for every identity field in a record being edited.

When a user edits an unrelated field, preserve the persisted identity and other server-owned values unless the approved contract explicitly says the edit should replace them. Send a new identity only after the user has explicitly changed that identity through the intended product flow and the correct selected identity is available.

For multi-source state, load prompts/review-multi-source-state.md when it applies. Distinguish absent, present-empty, and present-value; do not restore stale data through falsy fallbacks.

For server-backed persistent values:

- The API/DB is authoritative unless the approved contract explicitly defines a local-first or offline model.
- Browser storage may be a cache or draft, but must not silently override current server data.
- Scope cached/query state by all identity dimensions that affect the record, such as selected site/resource and period.
- On context changes, prevent data from the previous context being shown or submitted as current.
- Cancel or guard stale requests so a late response for an old context cannot overwrite the active context.

Do not invent ownership or update semantics. If the sources do not establish them, mark UNKNOWN and request a product decision when the ambiguity affects behavior or data integrity.

## 4. Reconcile differences without changing product scope

Compare expected and observed contracts field by field and operation by operation.

Classify each mismatch as:

- SPEC_GAP: intended behavior is missing or ambiguous in the expected contract.
- FE_MISMATCH: frontend request, mapping, state, or response handling differs from the expected contract.
- BE_MISMATCH: backend runtime validation or behavior differs from the expected contract.
- CROSS_LAYER_DRIFT: FE and BE disagree with each other.
- UNKNOWN: evidence is unavailable or insufficient.

The current implementation is evidence of observed behavior, not automatic proof of intended behavior. Do not rewrite the expected contract to match an implementation bug.

If the approved specification is clear but backend behavior disagrees, preserve the expected behavior, report backend drift, and keep backend changes outside an FE-only task. If the expected behavior itself is contradictory or materially ambiguous, stop for the specific product decision. Do not silently add fields, endpoints, state transitions, or product behavior to make the integration work.

## 5. Verification matrix

Map each applicable contract risk to a concrete test or runtime observation:

| Risk / invariant | Minimum relevant evidence |
|---|---|
| Operation-specific payload | Assert exact request keys for each method; prove excluded fields are absent |
| Backend allow-list | Verify the exact DTO/runtime validator for the operation; test unknown fields are rejected when that is the configured contract |
| Field ownership | Edit a non-identity field as a different actor and verify the persisted identity is unchanged |
| Explicit identity change | Change the assigned identity through the supported control and verify the intended ID/name is sent |
| Omitted/null/empty semantics | Test each representation that has distinct contract meaning |
| Collection mutation | Test replacement, clear, and omitted-key behavior as applicable |
| Server-authoritative value | Compare displayed/submitted value with the active resource's API response, not stale browser state |
| Context switching | Switch site/resource/period while requests are pending; verify the old result cannot populate or submit into the new context |
| Workflow retry/resubmit | Exercise returned/rejected data through correction and resubmission, retaining values that are not meant to change |
| Response consistency | Verify API response mapping, local cache/state update, and the resulting UI agree |

Unit tests should verify payload construction and field filtering at the request boundary. Integration tests should verify the backend DTO/runtime validator and service semantics. Frontend E2E should inspect the actual request method, route, headers, and body, then verify the observable terminal UI state.

Do not require every row for every task. Select only rows relevant to the approved flow and record N/A with a reason for the rest. Do not replace unavailable backend or browser evidence with an assumption.

## 6. Evidence and verdict

For every operation, produce an expected-versus-observed matrix:

| Operation | Expected contract | Observed FE | Observed BE | Alignment | Evidence / unknown |
|---|---|---|---|---|---|

Use only these statuses:

- PASS: concrete evidence shows all required layers match.
- FAIL: concrete evidence shows a contract mismatch or incorrect behavior.
- UNKNOWN: source or verification is unavailable.
- N/A: the operation is outside the approved scope, with a reason.

UNKNOWN is not PASS. A required contract failure blocks completion. If a repository is intentionally unavailable because the task is FE-only, implement only the approved FE scope and report the backend alignment as UNKNOWN or BLOCKED according to the plan's dependency/completion criteria.

## Deterministic validation

When a machine-readable contract exists, use contracts/cross-layer-contract.schema.json and scripts/cross-layer/validate-contract.ps1.

- Create one contract record per distinct operation.
- Keep request.fields as that operation's exhaustive allow-list.
- Do not place excluded fields in request.fields.
- Include field-level source and update semantics in field metadata when identity or persistence ownership matters.
- The validator's exact request/response field-set comparison is evidence; do not replace a failure with subjective review.

A validator failure blocks PASS. If no machine-readable contract is appropriate, the operation matrix above remains required evidence for Standard/High integration work.

## Report

Produce this compact report:

### Cross-Layer Contract

| Operation | Request allow-list | Excluded fields | FE | BE | Errors/state | Overall |
|---|---|---|---|---|---|---|
| ... | ... | ... | PASS/FAIL/UNKNOWN | PASS/FAIL/UNKNOWN | ... | ... |

### Data Ownership and Provenance
- Field / entity:
- Source of truth:
- Actor vs record owner:
- Update event / preserve rule:
- Evidence:
- Status: PASS / FAIL / UNKNOWN

### Mismatches
- Classification: SPEC_GAP / FE_MISMATCH / BE_MISMATCH / CROSS_LAYER_DRIFT / UNKNOWN
- Operation and field:
- Expected:
- Observed:
- Evidence:
- Scope/action:

### Verification
- Contract validator: PASS / FAIL / NOT RUN
- Unit/integration tests: PASS / FAIL / NOT RUN
- Frontend E2E/network evidence: PASS / FAIL / NOT AVAILABLE
- Residual unknowns:

Overall: PASS / FAIL / PARTIAL