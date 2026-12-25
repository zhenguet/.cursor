---
name: cross-layer-contract
description: Validate contracts across independently evolving components, services, and systems. Use for API, RPC, event, file, persistence, and other integration boundaries when the task changes or relies on that boundary.
---

# Integration Boundary Contract Validation

Validate the intended contract and the observed implementation separately. The goal is to establish that the relevant producer, boundary, consumer, and resulting behavior agree on the same inputs, outputs, ownership rules, state transitions, and failure semantics.

This is a reusable engineering capability, not a rule set for one product, repository, stack, or frontend/backend architecture. Do not assume that every project has a frontend, backend, HTTP API, database, authenticated user, or persistent business record.

## Trigger and scope

Load this skill when the task changes, depends on, or explicitly reviews a meaningful integration boundary, for example:

- A public or separately consumed API, RPC, GraphQL operation, SDK, plugin, or module interface.
- A message, event, queue, webhook, scheduled job, or asynchronous hand-off.
- A file import/export format, command-line interface, or inter-process exchange.
- A persistence boundary, external service, or adapter whose contract affects another component.
- Compatibility between independently versioned producers and consumers.
- A defect that may arise because two components interpret the same input, output, state, or ownership differently.

Do **not** load it for every ordinary function call or private implementation detail inside one cohesive component. Use it when the boundary is part of the requested change, is independently consumed, or is necessary to explain the observed defect.

The audit is symmetric: inspect both sides when their source is available. If the task is intentionally scoped to one side or the counterpart is unavailable, implement only the approved scope and mark the unverified side UNKNOWN. Do not infer alignment from a type declaration or documentation alone.

Ownership:
- `AGENTS.md` owns global scope, approval, risk, safety, and Git authorization.
- `reference-crosscheck.md` owns the pre-implementation evidence gate and plan structure.
- `project-init-contract.md` owns designing a new cross-application or integration contract.
- This skill owns the detailed boundary audit and operation-level evidence.
- `testing.md` owns test selection, execution, and UI E2E requirements where a UI exists.

Domain prompts should route here when the trigger matches; do not duplicate this full procedure in every stack prompt.

## 1. Separate expected contract from observed implementation

Never collapse requirements, documentation, and runtime behavior into one source.

### Expected contract sources

Read applicable sources in this order:

1. Current user request, approved issue/specification, acceptance criteria, and approved plan.
2. Product or business-flow requirements that define the behavior crossing the boundary.
3. Approved interface definition: API/RPC schema, event schema, file format, protocol, module contract, or compatibility policy.
4. Repository conventions and existing tests as supporting compatibility evidence, not as authority over an explicit current requirement.

Record source paths/links, revision or version, and relevant sections. When sources disagree, preserve each claim and report the conflict instead of choosing whichever is easiest to implement.

### Observed producer/caller

Inspect the real path that creates or initiates the interaction:

- Trigger, caller, producer, command, or user action.
- Values available at the point the boundary is crossed.
- Mapping, defaults, serialization, filtering, headers/metadata, credentials, and context.
- Retry, timeout, cancellation, ordering, or duplicate-delivery behavior when applicable.
- Response, acknowledgement, or return-value handling.

### Observed boundary and consumer/receiver

Inspect the actual contract enforcement and downstream behavior that exist in this project:

- Route/handler, RPC method, GraphQL resolver, event subscriber, file parser, command handler, adapter, or module entry point.
- Runtime schema/DTO/parser/validator and its configuration, when present.
- Mapping and transformation between the incoming representation and internal domain types.
- Authorization, ownership, state checks, persistence, and side effects when applicable.
- Output/response/acknowledgement mapping and error behavior.
- Relevant tests and runtime evidence.

Use the evidence appropriate to the boundary. For example:
- HTTP: inspect the exact method, route, parameters, request/response schema, runtime validation, handler, and consumer.
- GraphQL/RPC: inspect the exact operation or service method and its input/output schema.
- Messaging: inspect producer, topic/event type and version, consumer, ordering, delivery, retry, and idempotency semantics.
- Files/CLI: inspect the format or argument schema, parser, validation, compatibility, and observable result.
- Persistence: inspect the repository/adapter boundary, constraints, transaction behavior, and the system-of-record rules.

OpenAPI, generated clients, TypeScript interfaces, comments, and design documents are useful evidence, but they do not prove runtime behavior when the actual handler, parser, validator, or consumer is available.

## 2. Define one contract per distinct operation

Identify an operation by the details that make its behavior or compatibility distinct. Examples:

- HTTP: method + route + relevant version or parameters.
- GraphQL: operation name/type and its input/output shape.
- RPC: service + method + version.
- Messaging: topic/channel + event or message type + schema version.
- File/CLI: command or file format + version + input/output contract.
- Module: public entry point/interface + consumer-visible behavior.

Do not merge operations into one union contract merely because they share a screen, component, client, schema file, handler, or implementation helper. Conversely, do not create artificial operation records for private calls that are not meaningful boundaries.

For each applicable operation, record only the dimensions relevant to it:

| Contract dimension | Evidence to capture |
|---|---|
| Operation identity | Name, type, method/route, channel, command, or interface, plus version where relevant |
| Producer/caller | Exact implementation that emits or invokes the operation |
| Consumer/receiver | Exact implementation that accepts or handles it |
| Input shape | Allowed fields/arguments, types, required/optional, nullable, enums, and constraints |
| Excluded input | Fields/arguments that must not cross this boundary, when an allow-list applies |
| Absence/update semantics | Omitted, null, empty, default, clear, preserve, merge, or replace behavior where distinct |
| Context/auth | Tenant, workspace, account, environment, permission, credential, or other scope only when it affects the contract |
| Output | Response, event, file, return value, acknowledgement, and observable consumer behavior |
| Failure behavior | Error representation, retryability, idempotency, ordering, timeout, and recovery when applicable |
| State/side effects | Persistence, transaction, state transition, and external effects when applicable |

For structured inputs with a defined schema or allow-list, the permitted field/argument set must be explicit. Do not pass arbitrary form state, object properties, environment data, or unrelated metadata across the boundary. Distinct operations may have different input contracts even when they reuse the same internal data model.

For partial updates, establish the actual meaning of omitted, null, empty string, empty collection, and default values. Do not infer patch/replace behavior from a method name or implementation convenience. Verify collection semantics such as replace, append, merge, clear, or no-op only when collections are part of the operation.

## 3. Trace data provenance, ownership, and authority

For each behavior-significant value, identify the relevant properties:

- Source of truth or system of record: database, service, device, local file, external provider, user input, cache, or derived computation.
- Producer: who or what creates the value.
- Meaning and owner: what the value represents and which component or actor is allowed to change it.
- Update rule: whether it is immutable, derived, preserved, replaceable, or explicitly editable.
- Absence semantics: what missing, null, empty, or default means at this boundary.

Do not assume that two values with similar types have the same meaning. In particular, when a domain distinguishes the authenticated actor from a record subject, owner, assignee, approver, or creator, do not substitute one identity for another without an explicit contract rule. This is a conditional ownership check, not a blanket requirement that every project must contain identity fields.

Do not assume that the server, database, browser, cache, or local device is always authoritative. Identify the system of record for each relevant value from the approved product/architecture contract. Treat caches and derived state according to the documented freshness, invalidation, offline, and reconciliation policy.

When data is scoped by tenant, workspace, account, project, environment, device, resource, or another context, include only the dimensions that actually distinguish the data. Verify that context changes cannot leak data between scopes. For asynchronous work, check cancellation, correlation, ordering, or stale-result guards when an earlier operation could overwrite or affect a newer context.

Do not invent ownership, persistence, or update semantics. If evidence does not establish them and the ambiguity can change behavior or data integrity, mark UNKNOWN and request the smallest necessary product/architecture decision.

## 4. Reconcile differences without changing scope

Compare expected and observed contracts operation by operation.

Classify each mismatch as:

- `SPEC_GAP`: intended behavior or compatibility rule is missing or ambiguous.
- `PRODUCER_MISMATCH`: the caller/producer emits or invokes something different from the expected contract.
- `CONSUMER_MISMATCH`: the receiver/consumer validates or interprets the input differently from the expected contract.
- `BOUNDARY_DRIFT`: producer, consumer, schema, or deployed versions disagree with one another.
- `UNKNOWN`: evidence is unavailable or insufficient.

A mismatch may have more than one applicable classification; state the concrete evidence. The current implementation is evidence of observed behavior, not automatic proof of intended behavior. Do not rewrite the expected contract to match an implementation defect.

If the approved scope covers only one side, report counterpart drift or UNKNOWN without silently expanding the task into another repository, service, or team. If the specification itself is contradictory or materially ambiguous, stop for the specific decision. Do not add unrequested fields, operations, state transitions, or product behavior merely to make integration succeed.

## 5. Verification matrix

Select verification cases that match the actual boundary and risk. Do not require every row for every task.

| Risk / invariant | Minimum relevant evidence |
|---|---|
| Structured input shape | Assert allowed fields/arguments and prove excluded data is absent |
| Runtime enforcement | Exercise the actual parser/schema/validator/handler when one exists; verify unknown or malformed input according to its documented policy |
| Data ownership | Change one field while preserving unrelated values whose ownership must remain unchanged |
| Explicit ownership change | Verify that a change is made only through the authorized operation or control |
| Absence/update semantics | Test omitted, null, empty, default, clear, merge, or replace cases where their meanings differ |
| Collection behavior | Test replacement, append, merge, clear, and omitted-key behavior where applicable |
| Source-of-truth/freshness | Compare consumed or displayed values with the system of record and its documented cache/offline policy |
| Context isolation | Change a relevant scope/context while work is pending; verify data cannot cross into the wrong scope |
| Async delivery | Test duplicate, retry, timeout, reordering, replay, and idempotency only where the delivery model makes them relevant |
| State/side effects | Verify transaction boundaries, state transitions, and downstream effects where the operation mutates state |
| Output consistency | Verify that the returned/acknowledged result and downstream observable state agree with the contract |

Use the narrowest useful test level:
- Unit tests for producer mapping, serializers, parsers, and field filtering.
- Integration tests for the real boundary, runtime validation, consumer behavior, and persistence semantics.
- End-to-end tests only when a complete user or system journey is needed to prove behavior. Browser/network E2E is specific to frontend flows; do not require it for backend-only, CLI, batch, library, or other non-UI projects.

When the counterpart source or runtime is unavailable, test the in-scope side and mark the missing evidence UNKNOWN. Do not replace it with an assumption or claim full integration verification.

## 6. Evidence and verdict

For each relevant operation, produce an expected-versus-observed matrix:

| Operation/boundary | Expected contract | Observed producer | Observed consumer | Alignment | Evidence / unknown |
|---|---|---|---|---|---|

Use only these statuses:

- PASS: evidence proves the required in-scope contract and behavior match.
- FAIL: evidence proves a contract mismatch or incorrect behavior.
- UNKNOWN: source or verification is unavailable.
- N/A: the operation or check does not apply to the approved scope, with a reason.

UNKNOWN is not PASS. A required contract failure blocks completion. Missing counterpart evidence must remain visible in the plan and final report, with dependencies and completion impact stated separately.

## Deterministic validation

When a machine-readable contract is useful and supported by the project, use `contracts/cross-layer-contract.schema.json` and `scripts/cross-layer/validate-contract.ps1`.

- Prefer canonical `input` / `output` names. Legacy `request` / `response` aliases remain accepted for existing contracts; do not define both names for the same direction.
- Model only directions that actually exist. A one-way event/message may contain input and no output; an output-only operation is also valid when that matches the boundary. Do not fabricate request, response, or error objects to satisfy a template.
- Include `errors` only when the operation has a defined error contract. An absent error contract is different from claiming that every possible failure is modeled.
- The top-level `version` identifies the contract document version; `operation.version` identifies the protocol/interface version when applicable.
- Treat `metadata` as contract-significant. Keep descriptive notes outside it. The deterministic validator compares metadata on the operation, message, field, error, async-effect, and contract-document objects.
- Validate every contract instance against the JSON Schema with `scripts/cross-layer/validate-json-schema.py` before running the semantic comparison. JSON parsing alone is not schema validation.
- Use exact field-set comparison only where the boundary defines an exhaustive structured schema; do not force it onto unstructured protocols or private implementation details.
- A validator result is evidence about the modeled contract; it does not replace checking the actual runtime consumer.

A schema or semantic validator failure blocks PASS for the modeled contract. If a machine-readable contract is not appropriate, the operation matrix remains the evidence format for Standard/High-risk boundary changes.

## Report

Produce a compact report proportional to the scope:

### Integration Boundary

| Operation | Input/schema | Producer | Consumer | Errors/state/effects | Overall |
|---|---|---|---|---|---|
| ... | ... | PASS/FAIL/UNKNOWN | PASS/FAIL/UNKNOWN | ... | ... |

### Data Provenance and Ownership
- Value / field:
- System of record:
- Producer and owner:
- Update/preservation rule:
- Evidence:
- Status: PASS / FAIL / UNKNOWN / N/A

### Mismatches
- Classification: SPEC_GAP / PRODUCER_MISMATCH / CONSUMER_MISMATCH / BOUNDARY_DRIFT / UNKNOWN
- Operation and value/field:
- Expected:
- Observed:
- Evidence:
- Scope/action:

### Verification
- JSON Schema validation: PASS / FAIL / NOT RUN / N/A
- Semantic contract validation: PASS / FAIL / NOT RUN / N/A
- Unit/integration tests: PASS / FAIL / NOT RUN
- End-to-end evidence: PASS / FAIL / NOT AVAILABLE / N/A
- Residual unknowns:

Overall: PASS / FAIL / PARTIAL


## Stable API and Interface Design

The upstream `api-and-interface-design` capability is consolidated into this boundary skill. Apply these principles only when the requested change touches a public, shared, or independently consumed interface:

1. **Contract first:** identify the operation, request/input shape, response/output shape, ownership, error semantics, compatibility expectations, and version before implementing either side.
2. **Validate at the boundary:** parse and validate untrusted inputs at the receiving boundary; do not rely only on compile-time types or caller discipline.
3. **Consistent errors:** keep error categories and response semantics predictable across related operations; do not leak internal details or silently convert failures into success-shaped responses.
4. **Prefer compatible additions:** prefer additive, backward-compatible changes when consumers may be deployed independently. Treat renames, removals, narrowed accepted values, and changed defaults as compatibility changes requiring explicit scope.
5. **Make retries safe:** define idempotency and duplicate-delivery behavior for operations that may be retried, submitted more than once, or delivered asynchronously.
6. **Use stable, domain-oriented names and types:** distinguish input from output types and model variants explicitly where this improves the public contract.

These are design checks, not permission to redesign a working API. Follow the authoritative spec, existing compatibility policy, and approved task scope.
