# REFERENCE CROSSCHECK

## Trigger

Read this prompt before Standard or High implementation, planning, refactoring, or spec-driven review.

Skip for Trivial and Quick work that passes the Quick gate in `AGENTS.md`. Do not produce a reference map, Implementation Risk Contract, plan, or approval gate for those tasks unless the user explicitly requests one.

The goal is to collect enough evidence to make implementation decisions confidently — not to hit a file count or reference quota.

Global scope, risk, approval, safety, and stop policy are defined in `@.cursor/AGENTS.md`. Detailed graph discovery, freshness, and context-efficiency procedures are owned by `context-management.md`; load that overlay when its trigger applies.

## Evidence standard

Collect enough evidence to answer:

1. What should happen?
2. What currently happens?
3. What existing implementation establishes the convention?
4. What contract or test constrains the change?
5. What callers or consumers can be affected?

A reference is useful **only** if it validates or changes an implementation decision.

There is **no fixed reference-count requirement**. Prefer the smallest sufficient evidence set. Add another reference only when the current evidence leaves a material decision unresolved, reveals broader impact, or requires an independent confirmation.

Do not treat reference collection as completion. Do not implement Standard/High work until the reference map and defect-prevention gate are present in the approved plan, unless an explicit evidence-sufficient waiver is recorded.

## Requirement traceability

Before drafting or presenting any implementation plan, load and complete prompts/requirement-traceability.md. It owns source inventory, atomic requirement extraction, dispositions, forward/reverse coverage, the pre-approval reviewer, and the required plan ledger. This gate applies to all project types and all explicitly requested plans; the depth of unrelated technical investigation remains risk-proportional.

## Discovery order

### 1. User-provided context

Read first:

- Tagged target files and folders
- Attached spec, ticket, plan, or `*.plan.md` (an existing plan is a first-class input, not a reason to generate another)
- Explicit legacy or peer references
- Relevant linked specifications, contracts, design references, dependency tasks, and accepted review/decision comments identified by those sources

Do not stop after reading a short ticket summary when it points to a detailed specification, design, interface contract, or acceptance source. Read each materially relevant linked source and record its revision in the source inventory; mark inaccessible references UNKNOWN instead of silently skipping them.

Before drafting a plan, apply the existing-plan reuse gate in `AGENTS.md` and the discovery/status procedure in `autonomous-execution.md`. Search the target workspace for a plan matching the exact task ID and scope. Reuse and continue that plan's existing TODOs; create a new plan only when no matching plan exists or the requested scope is materially different.

Treat these as the starting set; do not replace them during discovery.

### 2. Repository context

Resolve the target git repository before searching. Do not assume every task belongs to one product.

Read when relevant:

- `CONTEXT-MAP.md` and the matching context `CONTEXT.md` when they exist (product paths, stack, and repo profile live there — not in this prompt)
- Repository or module README (architecture / setup)
- Relevant spec and shared conventions
- Target implementation and its public boundary

### 3. Structural discovery

When `graphify-out/graph.json` exists at the workspace root:

1. Use `graphify query "<feature or symbol>"` or MCP `query_graph` for feature, route, operation, class, or symbol discovery.
2. Use `graphify path "<A>" "<B>"` or MCP `get_neighbors` / `shortest_path` for callers, callees, and dependency paths.
3. Use MCP `god_nodes` or `graphify query` with blast-radius intent for shared or public changes.

Use targeted file search when the graph is missing, stale, or does not cover documentation, configuration, or non-code assets.

**Graph evidence is discovery evidence, not source-of-truth proof.** A graph edge/path can identify candidate callers, callees, and impact routes, but it does not prove what the implementation does. Read every source, consumer, schema, test, or configuration file that you cite as behavioral evidence. If a graph identifies a relevant path, inspect the relevant code at that path before drawing a behavior or compatibility conclusion.

### 4. Peer selection

Choose a peer with the same structural role, not merely a similar name.

Examples:

- Backend: controller/resolver/router, application/service, repository/adaptor, mapper
- Frontend: page shape, query layer, persistence behavior, shared component
- Tests: same framework, test level, fixture style, and boundary
- Contracts: schema, DTO, validation, pagination, and error shape

Record what differs so the peer is not copied blindly.

### 5. Legacy parity

Read legacy code only when the request requires porting or parity.

Record:

- Behavior being preserved
- Legacy assumptions that should not be carried forward
- Missing or ambiguous parity evidence

If legacy is irrelevant, mark it `N/A`.

---

## Defect-prevention gate — BEFORE IMPLEMENTATION

This gate applies to Standard/High implementation only. Trivial/Quick implementation follows the execution gate in `AGENTS.md` and proceeds directly to the smallest safe change plus proportional verification.

Do not treat the implementation plan as complete until the task has a concise **Implementation Risk Contract**.

### 1. Must-hold invariants

State the 2–5 most important invariants that must remain true after the change.

Examples:

```text
I1: Only authorized users can perform the mutation.
I2: PENDING can transition to APPROVED only once.
I3: The response shape remains compatible with existing consumers.
I4: A successful mutation leaves the UI query state consistent with the new dataset.
```

### 1a. Stateful work and competing actions

Use this matrix only when the changed flow has a concrete state-conflict risk: an action can overwrite/discard in-progress work; two or more actions can conflict over or invalidate the same resource while one is pending; or an asynchronous completion can be applied after the target/context has changed. Do **not** trigger a full matrix merely because a function is async or a single status field changes.

For Standard/High work matching that trigger, the Implementation Risk Contract MUST contain one focused matrix covering only the affected states and actions:

| Current state / work status | Action (including alternate entry points) | Guard / precondition | Expected transition | Observable outcome / verification |
|---|---|---|---|---|
| Relevant stable, dirty, or pending state | Contract-relevant action affecting the same work/resource | Approved precondition and execution guard | Allowed transition or explicit rejection | Success, unavailable action, or clear recoverable result; mapped test/evidence |

For the applicable flows, establish:

- What work is dirty/in-progress, who owns it, and which actions or context changes could replace or discard it.
- Whether selecting another target, refreshing/refetching, retrying, or starting another action can overwrite that work. Preserve it unless the authoritative contract defines an explicit save, discard, or replacement transition.
- Which actions are actually mutually exclusive under the contract. Inspect every relevant entry point (controls, menus, shortcuts, callbacks, callers, confirmation handlers), not only the primary button.
- Whether the exposed affordance and execution-boundary guard agree. For UI, forbidden actions must be unavailable or explain rejection; for API/CLI/service callers, rejection must have an observable contract-level result. Do not classify a documented idempotent/duplicate no-op as a defect.
- Whether an async completion is still bound to the resource, request, and context that started it. A late, cancelled, or superseded result must not mutate a newer target or draft.
- Whether failure/cancellation leaves the previous valid state and in-progress work recoverable.

Map each material invariant to an implementation TODO and regression verification. These are defect-prevention checks, not permission to invent product behavior: follow contract-defined discard, replacement, concurrency, and rejection semantics. If the trigger does not apply, state N/A briefly; do not manufacture a matrix.

### 2. Counterexamples

For every high-risk invariant, attempt at least one concrete counterexample **before coding**.

Use realistic failure modes:

- empty/null/boundary input
- **near-valid input that a shallow validator/parser could incorrectly accept**
- duplicate submission/message
- concurrent actors
- stale state or stale response
- **async enrichment/secondary lookup still loading when the user can act**
- **partial derived state: primary data is visible but required secondary data has not been merged yet**
- **secondary lookup failure, cancellation, or replacement by a newer request**
- timeout / partial dependency failure
- permission mismatch
- pagination/filter result shrink
- malformed or unexpected payload
- normalization/representation variants when the domain permits them (trimmed vs internal whitespace, Unicode/full-width forms, case folding, repeated delimiters, equivalent encodings)

The plan must state the expected safe behavior for each counterexample.

For async enrichment or multi-source UI state, explicitly define the action boundary:

```text
Primary data loaded
+ required secondary data pending
→ action must not consume incomplete derived state
```

Choose one contract backed by the product behavior: disable/block the action, wait for the secondary data, or compute the authoritative value synchronously at action time. Do not leave the user-action path dependent on a fire-and-forget state update.

Also verify that a stale value from a previous request cannot be mistaken for the current request's completed state.


### 2a. Query / result-set consistency

When one logical search/filter condition affects multiple result surfaces, treat them as one semantic dataset.

Verify all applicable dimensions use the same predicate:

```text
search/filter
→ result content
→ pagination
→ total/count/page count
→ ordering
→ export/CSV/download
→ summary/aggregate
```

In particular:

- Verify whether filtering happens before pagination, or that the API supplies a filtered count/page contract.
- Do not filter only the already-paginated page while retaining totals/page counts from the unfiltered dataset.
- Trace every consumer of the applied search state; removing or renaming a filter for one output requires proving equivalent semantics for every other output.
- Challenge a multi-page dataset where the filter removes records from the current page and a later page contains matches.
- Challenge an export/CSV generated from the same search conditions and verify that it contains the same semantic predicate as the visible result.

A missing predicate on one result surface is a contract inconsistency, not a cosmetic difference.

### 3. Validation/normalization rules

When the task adds or changes a validator, parser, formatter, sanitizer, or normalizer, do not verify only obvious-valid and obvious-invalid examples.

Explicitly check the nearest plausible false-positive boundary:

```text
Rule → obviously valid → obviously invalid → near-valid false-positive → expected rejection/normalization
```

Examples are classes, not a list of bugs to copy:

- email/token: internal whitespace or other characters outside the accepted grammar
- identifier: repeated, leading, or trailing separators
- numeric/length input: just-inside vs just-outside limits
- normalized text: trimming vs characters that must remain invalid
- representation: Unicode/full-width, case, or equivalent encoding variants

If the domain has an established parser/library or canonical validation rule, prefer it over inventing a shallow approximation.

Do not create a permanent prompt/reference entry for every newly discovered concrete value. Generalize the failure into a reusable rule or scenario class; add a concrete example only when it is necessary to explain an otherwise ambiguous contract.

### 4. End-to-end flow contract

For every behavior-changing flow, record the semantic chain:

```
trigger/caller → entry point → inputs → transformations → consumer → required preconditions → terminal outcome
```

Verify:

- required downstream context is propagated from the authoritative source
- behavior-significant inputs are not ignored, discarded, overwritten, or replaced by unsafe defaults
- distinct semantic inputs/actions/resources do not accidentally converge to the same downstream operation
- the consumer's actual required contract is satisfied, including route/API/runtime preconditions
- the advertised user action reaches its intended terminal outcome
- paired operations preserve resource/entity identity where applicable

Challenge at least one applicable counterexample:

- missing required context
- ignored action-specific input
- stale/default context
- semantic collapse of two distinct intents
- syntactically valid but semantically incomplete destination state
- visible action with no real terminal operation
- wrong resource/entity selected after a mapping or boundary transformation

This is a global failure-class check. Do not add feature-specific examples to the general prompt.

### 4a. Integration boundary contract audit

When the requested change creates, consumes, or modifies a meaningful integration boundary, load the cross-layer-contract skill before the plan is considered complete. This applies to one-sided work as well as changes that span multiple components or repositories. Do not trigger it for ordinary private calls inside one cohesive component.

First identify the actual boundary type and the components on each side. Do not assume the project has a frontend/backend split or even a server:

- HTTP: keep each distinct method + route + relevant version/parameters as a separate operation.
- GraphQL/RPC: keep distinct operations or service methods separate when their contracts differ.
- Messaging: identify producer, channel/topic, message type/version, consumer, and delivery semantics.
- File/CLI/module interfaces: identify the public command, format, entry point, input/output schema, and consumer.
- Persistence/external adapters: identify the adapter boundary and the source-of-truth/update contract.

For each applicable operation:

- Separate the expected contract (approved request/spec and interface design) from the observed producer and consumer behavior.
- Inspect the caller/producer, mapping, serializer/parser, defaults, and values at the boundary.
- Inspect the actual receiving handler/parser/validator, runtime schema enforcement, downstream mapping, and side effects when those sources exist. Generated types or documentation alone do not prove runtime behavior.
- Define the allowed structured input shape and excluded fields where an allow-list applies. Keep distinct operations separate even if they reuse one model or helper.
- Record omitted/null/empty/default semantics and collection update behavior when those distinctions affect the contract.
- Trace data provenance and ownership where different actors, records, or systems can supply similar-looking values.
- Check context isolation, freshness, retries, ordering, and idempotency only when the boundary's data/delivery model makes them relevant.

The approved Standard/High-risk plan MUST contain a compact integration matrix when a meaningful boundary is in scope:

| Operation / boundary | Producer / caller | Expected contract / allowed input shape | Consumer / runtime validation | Output + errors / effects | Data ownership / update semantics |
|---|---|---|---|---|---|

If the task is intentionally limited to one side or the counterpart source/runtime is unavailable, mark that side UNKNOWN and record the dependency and completion impact. Do not expand the task into an unapproved repository/service. A missing or ambiguous product rule is a SPEC_GAP; an explicit expected-vs-observed mismatch must not be silently resolved by copying the implementation.

### 5. State transitions

If the task changes status, lifecycle, or approval, record the relevant `Current state + action → next state`, forbidden transitions, and duplicate-execution behavior. When the state-conflict trigger in §1a applies, put these details in that same matrix—do not create a second state matrix. For a simple one-step transition with no competing action or in-progress work at risk, a concise transition note is sufficient.

### 6. Boundary matrix

For API, DB, queue, external service, cache, or file boundaries, record:

```text
Boundary | Input | Output | Failure | Retry | Duplicate | Transaction timing
```

Do not implement an external side effect until its transaction timing and failure behavior are understood.

### 7. Data mutation impact

For write operations, explicitly identify:

- affected entities/rows
- expected row-count/cardinality changes
- ordering/pagination impact
- cache/state invalidation
- downstream events/notifications
- authorization/ownership checks

### 8. Verification mapping

Map each important invariant/counterexample to verification:

```text
Invariant/counterexample → test / runtime check / validator / evidence
```

A scenario with no verification path becomes an explicit residual risk, not an implied PASS.

### Complexity rule

Do not generate a giant analysis document. Use only the invariants and scenarios that can realistically fail in the touched flow.

Prefer **general failure classes over feature-specific examples**. When a bug reveals a missing rule, update the canonical prompt/skill that owns that rule. Do not accumulate a catalog of individual screens, field names, ticket numbers, or one-off values in general prompts.

## Output

For every explicitly requested implementation plan, include the Requirement Source Inventory, Requirement Traceability Matrix, and Plan Completeness Review result defined in prompts/requirement-traceability.md, regardless of project type or risk. For Standard/High implementation, also include the full Scope contract, Reference files crosscheck, and Implementation Risk Contract before approval. The approved Scope contract becomes the exact boundary for later implementation, review, and testing.

Include this block:

```text
### Scope contract

Authoritative source:
- Type: user request | issue/spec | acceptance criteria | bug report
- Link/path and version/revision:
- Exact requested behavior or reported symptom:

In scope:
| ID | Source evidence | Expected observable behavior | Planned change boundary | Verification |
|----|----------------|-----------------------------|-------------------------|--------------|
| R1 | ... | ... | ... | ... |

Out of scope:
| Observation | Evidence | Why it is outside the approved request | Follow-up |
|-------------|----------|----------------------------------------|-----------|
| ... | ... | ... | separate task | 

Scope rules:
- Every implementation change must map to an In-scope requirement ID.
- Repository conventions and code quality standards constrain implementation; they do not add product behavior.
- Bug fixes cover the reported symptom and evidenced causal chain, not neighboring defects.
- Feature work covers stated acceptance criteria, not adjacent enhancements or polish.
- Any necessary scope expansion requires a revised plan and explicit approval before the additional change.
```

Rules:

- If only a bug report exists, derive the requirement from the exact reported symptom and confirmed reproduction; do not invent adjacent acceptance criteria.
- If there is no spec/report evidence for an assumed behavior, mark it unknown or out of scope rather than treating it as a requirement.
- Keep out-of-scope findings in a separate register throughout implementation and review; do not silently fix them.
- The approved plan is the source of truth for scope. New files may be needed, but every behavior-changing hunk must still map to an approved requirement.
- If the task/spec/report is ambiguous or contradictory, stop before coding and request the specific product decision.

For Standard/High implementation, include the Scope contract, Reference files crosscheck, and Implementation Risk Contract before approval. For Trivial/Quick implementation, use a concise in-scope/out-of-scope register and skip the full evidence/risk block unless the user explicitly requests a formal plan.

Every implementation plan MUST also copy the complete `Agent Execution TODO`, `Review / Fix / Test Cycles`, and `Verification Evidence` blocks from `autonomous-execution.md`. Mark T01–T03 checked when plan preparation is complete; leave T04–T12 unchecked until the relevant work is actually completed. The same TODO structure applies to formal Quick/Trivial plans; their risk-contract item may be checked as N/A with a reason.

```text
### Reference files crosscheck

| Role | File | Decision informed | Do not copy |
|------|------|-------------------|-------------|
| Spec | path | ... | ... |
| Target | path | ... | ... |
| Peer | path | ... | ... |
| Test/schema | path | ... | ... |
| Legacy | path or N/A | ... | ... |

Evidence answers:
1. Should happen: ...
2. Currently happens: ...
3. Convention source: ...
4. Contract/test constraint: ...
5. Callers/consumers: ...

### Integration Boundary Contract Matrix (when a meaningful boundary applies)

| Operation / boundary | Producer / caller | Expected contract / allowed input shape | Consumer / runtime validation | Output / errors / effects | Data provenance / update semantics |
|---|---|---|---|---|---|
| ... | ... | ... | ... | ... | ... |

Use the boundary type that exists in the project. Mark N/A when no meaningful integration boundary is in scope. Mark an unavailable counterpart UNKNOWN rather than assuming alignment.

### Implementation Risk Contract

Invariants:
- I1: ...
- I2: ...

Counterexamples:
- C1: scenario → expected safe behavior → verification
- C2: scenario → expected safe behavior → verification

State transitions: ... | N/A
End-to-end flow contract: ... | N/A
Boundary matrix: ... | N/A
Data mutation impact: ... | N/A
Residual unknowns: ...

Gaps / unknowns: ...
Waiver (if evidence-sufficient): ...
```

Rules:

- Every cited source/test/schema/configuration path used to support a conclusion must be read at the relevant lines or symbols. Graph traversal may identify paths to inspect but does not replace reading those paths.
- Do not list search results or graph candidates as verified evidence until the relevant source was inspected.
- State blocked or missing evidence explicitly.
- If the required behavior or product intent remains materially unresolved, ask before implementation.
- Do not infer product intent from code, peers, or legacy behavior.
- Technical evidence gaps alone do not require asking when the required behavior is already clear from the request or spec.

For a new frontend page, continue with the new-page gate in `frontend-vercel-skills.md`.

## Done

- [ ] Target repository resolved; context `CONTEXT.md` read when it exists.
- [ ] User-provided context and materially linked sources read first.
- [ ] Universal requirement-traceability gate completed for every requested plan.
- [ ] Five evidence questions answered or gaps recorded.
- [ ] Each cited reference informs a decision.
- [ ] Implementation Risk Contract completed before coding.
- [ ] High-risk invariants challenged with concrete counterexamples.
- [ ] Async secondary/derived state is safe at every user-action boundary when applicable.
- [ ] Each distinct integration operation has its own contract when a meaningful boundary applies; use an exact input allow-list where the protocol defines one.
- [ ] Producer and consumer implementations/runtime validation were compared where available, or missing-side evidence is marked UNKNOWN.
- [ ] Data provenance, ownership, and absent/null/empty/update semantics were verified where they affect the boundary.
- [ ] Validators/parsers/normalizers challenged against near-valid false positives and normalization boundaries when applicable.
- [ ] State transitions defined when applicable.
- [ ] Boundary and data-mutation impact checked when applicable.
- [ ] Every important invariant/counterexample has a verification path or explicit residual risk.
- [ ] Peer selected by structural role when a convention decision needed it.
- [ ] Caller, consumer, test, or schema evidence included where it changes risk.
- [ ] Legacy checked only for parity work.
- [ ] Differences and unknowns recorded.
- [ ] General rules updated instead of accumulating one-off bug examples when a reusable rule was missing.
