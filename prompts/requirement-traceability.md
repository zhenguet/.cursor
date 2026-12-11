# REQUIREMENT TRACEABILITY

## Trigger and ownership

Load this prompt for every explicitly requested implementation plan, regardless of project type, language, architecture, or risk rating. Requirement coverage is mandatory; the amount of technical investigation is risk-proportional.

For direct Quick/Trivial implementation without a formal plan, retain a concise requirement/disposition ledger. Do not silently omit explicit behavior because a task appears small.

This prompt owns source inventory, atomic requirement extraction, requirement dispositions, bidirectional requirement↔TODO coverage, source freshness, and the pre-approval plan completeness gate. Overall risk, scope, approval, and stop policy remain in AGENTS.md. Evidence collection and defect-prevention detail remain in reference-crosscheck.md.

## 1. Build a source inventory before writing the plan

Inventory every source applicable to the requested outcome. The source set is project-neutral and may include:

- Current-turn user instructions, supplied files, issue/work-item descriptions, acceptance criteria, reproduction steps, and relevant issue comments.
- Product/functional specifications, user stories, use cases, UX/UI specifications, screenshots, prototypes, design files, workflow descriptions, and approved product decisions.
- API/RPC/GraphQL contracts, event/message schemas, CLI or file-format contracts, data dictionaries, database schemas/constraints, configuration contracts, and external-provider documentation.
- Architecture documents, ADRs, dependency maps, deployment/infrastructure definitions, operational runbooks, policy/regulatory constraints, and security requirements.
- Relevant source code, tests, fixtures, runtime behavior, logs, and project conventions — as evidence of what exists and how it behaves, not as independent authority for product intent.
- Relevant design/review feedback and linked work items when the task or supplied material points to them. Distinguish an accepted decision from a suggestion or unresolved comment.

Do not assume every category exists or load every document in the repository. Select sources based on the requested outcome and follow material links/cross-references far enough to resolve behavior. For example, when a ticket points to a screen specification that points to an interface contract, inspect both; do not treat the ticket's short summary as the complete specification. Do not indiscriminately traverse unrelated links.

Record this compact inventory:

| Source ID | Artifact / locator | Authority and role | Revision / ref / last-updated evidence | Inspected sections | Status / gap |
|---|---|---|---|---|---|
| S1 | ... | User request / issue / spec / contract / design / implementation evidence | ... | ... | READ / UNKNOWN / N/A |

Use a commit/ref and file revision/hash when available. For attachments or systems without stable revisions, record the supplied filename, URL, timestamp, or retrieval context. Re-check the latest applicable version before finalizing the plan. If a source changes during planning, reconcile the change before presenting the plan.

### Authority and evidence

Do not confuse authority with recency:
- The current user instruction controls the requested work and any explicit scope limit.
- The applicable approved specification, acceptance criteria, interface contract, or explicit product decision defines expected behavior within that request.
- Supporting documents and relevant comments clarify the requirement only to the extent that they are applicable and not contradicted by a higher-authority decision.
- Existing code, tests, peers, logs, and runtime observations establish current behavior or technical constraints; they do not silently override an explicit requirement.
- If authoritative sources conflict, do not choose whichever is easiest or newest by default. Record the exact conflict and mark the affected requirement SPEC_GAP until resolved.

Do not stop after reading a short ticket summary when it points to a detailed specification, design, interface contract, acceptance source, dependent task, or relevant review decision. Read each materially relevant linked source and record its revision. If a linked source is inaccessible or incomplete, mark it UNKNOWN; do not treat lack of access as evidence that the requirement does not exist.

## 2. Extract atomic requirements — do not summarize away detail

Create one stable requirement ID per independently verifiable outcome or constraint. Preserve all applicable details from tables, diagrams, field definitions, examples, footnotes, linked references, negative requirements, and acceptance criteria. Do not collapse several separately testable behaviors into a vague item such as "integrate API" or "update screen".

Check the applicable dimensions for the project, without assuming a frontend/backend architecture:

- Actors, permissions, triggers, inputs, outputs, visible outcomes, and user/system actions.
- Business rules, calculations, validation, defaults, boundary cases, state/lifecycle transitions, and forbidden transitions.
- Data ownership, source of truth, persistence, side effects, idempotency, retries, partial success, and error behavior.
- Interfaces between components or systems: API/RPC, events/messages, files, CLI, persistence, database, queues, external providers, plugins, or other public boundaries.
- Operational, performance, security, privacy, accessibility, compatibility, migration, deployment, and observability constraints when stated or materially required by the requested outcome.
- Explicit exclusions and "must not" behavior.

Trace linked requirement detail to the exact file/section/symbol/diagram node where possible. When a specification defines a visible action or output, trace the applicable data source, transformation, interface, persistence/effect, consumer, and observable result. Do not force UI/API layers onto projects where they do not exist; mark N/A with a reason.

## 3. Give every requirement an explicit disposition

Use exactly one primary disposition for each requirement:

| Disposition | Meaning | Required plan treatment |
|---|---|---|
| IN_SCOPE | This task must deliver the behavior or constraint. | Map to one or more task TODOs and verification evidence. |
| SATISFIED_EXISTING | The target baseline already satisfies it. | Cite the actual path/symbol and relevant test/runtime evidence; state whether regression verification is needed. |
| EXTERNAL_DEPENDENCY | The outcome depends on another component, repository, team, service, or delivery. | Identify owner, contract, local work that can proceed, dependency gate, and integrated-completion condition. |
| SPEC_GAP / UNKNOWN | Intent conflicts, a material rule is ambiguous, or required source/evidence is unavailable. | State the exact unresolved question or evidence gap; do not guess or claim full coverage. |
| OUT_OF_SCOPE | It is unrelated to the requested outcome or explicitly excluded by an authoritative scope decision. | Cite evidence and reason; keep it in the separate out-of-scope register. |

### Scope boundary is not implementation ownership

A requirement can be in scope even when its data or operation is owned by another module or system. Do not label it OUT_OF_SCOPE merely because the task is FE-only, BE-only, limited to one repository, or assigned to one team.

Separate:
- Work that can be completed in the current repository/team now.
- Work requiring another owner or system.
- The contract/interface between them.
- The dependency gate and condition for calling the end-to-end outcome integrated.

A requirement marked SATISFIED_EXISTING must be supported by inspected code and relevant verification evidence; a filename, type declaration, mock, or search result alone is insufficient. If the new change changes its preconditions or consumers, map the affected regression check to a TODO.

## 4. Run a bidirectional coverage audit

Before the plan is complete, verify both directions.

### Forward audit — source to plan

- Every applicable source requirement has an ID and an explicit disposition.
- Every IN_SCOPE requirement maps to at least one concrete TODO and a verification method.
- Every EXTERNAL_DEPENDENCY has an owner, contract, locally actionable work, and integrated-completion condition.
- Every SPEC_GAP / UNKNOWN is visible as a blocker, decision, or residual unknown; it is not hidden in prose.
- Every SATISFIED_EXISTING claim has concrete implementation evidence.
- Every explicit exclusion remains visible in the out-of-scope register.

### Reverse audit — plan to source

- Every task-specific TODO maps to one or more requirement IDs, or is clearly identified as a necessary enabling, coordination, or verification task.
- No TODO adds unrequested product behavior, adjacent cleanup, or speculative enhancements.
- No required screen element, command, state, operation, data flow, output, or failure path is left without a plan task or evidence-backed disposition.
- No dependency is mistaken for an exclusion, and no existing implementation is mistaken for proof of user intent.

Do not infer requirements from code, peers, architecture, tests, or quality preferences. Those sources establish observed behavior and technical constraints, not product intent. Likewise, do not use the target repository boundary to discard a consumer requirement merely because its producer is elsewhere.

## 5. Independent pre-approval plan review

Before presenting a plan, invoke agents/plan-completeness-reviewer.md in a separate read-only context when the runtime supports isolated reviewers. Supply:
- Current user request and explicit scope constraints.
- Source inventory and exact source revisions/refs.
- Access to the underlying sources, not only the plan author's summary.
- Atomic requirement ledger and proposed dispositions.
- Complete draft plan and all task-specific TODOs.
- Target repository/ref and known repository/team/platform boundaries.

The reviewer must re-read relevant sources rather than relying on the plan author's summary. Resolve every MISSING, PARTIAL, misclassified, or orphan item, then rerun the review. A plan is coverage-PASS only when every applicable requirement has a valid disposition and all IN_SCOPE requirements map to TODOs and verification.

If isolated review is unavailable, perform a separate source-by-source and reverse-TODO pass, explicitly mark the independent review UNAVAILABLE, and never claim that an independent reviewer passed.

Revalidate source revisions immediately before plan presentation and again before implementation begins. If a material source change alters requirements or scope, update the same plan and obtain renewed approval for the changed scope before implementation.

## 6. Required plan sections

Every explicitly requested implementation plan MUST include the following. Keep tables compact for small tasks; do not remove the traceability itself.

### Requirement Source Inventory

| Source ID | Artifact / locator | Authority and role | Revision / ref | Inspected sections | Status / gap |
|---|---|---|---|---|---|
| S1 | ... | ... | ... | ... | READ / UNKNOWN / N/A |

### Requirement Traceability Matrix

| R-ID | Atomic expected behavior / constraint | Source ID + exact locator | Disposition | Plan TODO(s) | Verification / evidence |
|---|---|---|---|---|---|
| R1 | ... | S1, section / line / symbol | IN_SCOPE / SATISFIED_EXISTING / EXTERNAL_DEPENDENCY / SPEC_GAP / OUT_OF_SCOPE | T13 / evidence / blocker | ... |

### Plan Completeness Review

- Reviewer: plan-completeness-reviewer / UNAVAILABLE (state which)
- Source-to-requirement audit: PASS / NEEDS_REVISION / BLOCKED
- Requirement-to-TODO audit: PASS / NEEDS_REVISION / BLOCKED
- Findings and disposition: ...
- Source revisions rechecked at: ...

Rules:
- Every relevant source requirement has exactly one disposition; no requirement is silently omitted.
- Every IN_SCOPE item maps to a concrete plan TODO and verification.
- EXTERNAL_DEPENDENCY identifies the owner, local work, dependency gate, and integrated-completion condition. Do not call it OUT_OF_SCOPE merely because another repository/team owns it.
- SATISFIED_EXISTING cites inspected code plus relevant test/runtime evidence.
- SPEC_GAP / UNKNOWN records the exact missing decision/evidence and its impact.
- OUT_OF_SCOPE cites an explicit scope boundary or why the observation is unrelated.
- Every task TODO maps back to one or more requirement IDs, or is labeled a necessary enabling/coordination/verification task.

## Done

- [ ] User request and all materially linked sources were inventoried.
- [ ] Source authority and revisions/refs were recorded or gaps marked UNKNOWN.
- [ ] Requirements were decomposed into atomic, independently verifiable IDs.
- [ ] Every requirement has one evidence-backed disposition.
- [ ] Every IN_SCOPE requirement maps to task TODO(s) and verification.
- [ ] Every EXTERNAL_DEPENDENCY has an owner, local action, gate, and integrated-completion condition.
- [ ] Every task TODO maps back to a requirement or necessary enabling/verification task.
- [ ] OUT_OF_SCOPE items are separate and have evidence/reasons.
- [ ] Independent plan-completeness review passed, or its unavailability is explicitly recorded without claiming independence.
- [ ] Source revisions were rechecked before plan presentation and before implementation start.
