# FRONTEND

## Trigger

Read this prompt for React, Next.js, TypeScript, component, hook, page, state, client-flow, and frontend behavior changes.

Use only when selected by `AGENTS.md` routing.

### Conditional skills

- `frontend-vercel-skills.md`: choose upstream frontend skills only when their signals match.
- `cross-layer-contract`: MUST load when frontend work creates, consumes, or changes a meaningful API/integration contract. Compare the frontend producer with the actual consumer/runtime validation when available; mark unavailable counterpart evidence UNKNOWN.
- `ui-interaction-contract`: user-visible action, form submission, navigation, loading/success/failure, or async interaction.
- `review-multi-source-state`: multiple sources represent the same logical field at the action boundary.
- `ui-design-to-code` + `ui-design-validator`: screenshot/Figma/mockup implementation.

Global risk, approval, evidence, context, and verification policy lives in `AGENTS.md`.

## Context gate

Before editing:

1. Resolve repository, target files, and public boundary.
2. Standard/High: complete the `Implementation Risk Contract` in `reference-crosscheck.md`.
3. Standard/High: inspect the full target, direct flow, relevant callers/consumers, and one structural peer when needed.
4. Trivial/Quick: use targeted reads; expand only when impact evidence requires it.
5. Trace the relevant component → state/hook → data/API/store flow.
6. Load only triggered skills.

For behavior-changing work, every important invariant/counterexample must have a verification path or explicit residual risk before implementation.

For a new page/route, complete the design/reference gate before editing the page entry file.

## Core implementation contract

### Components and state

- Preserve existing component APIs unless explicitly changed.
- Reuse existing components, hooks, utilities, and repository patterns.
- Prefer derived values and event-driven updates over unnecessary state/effects.
- Keep state ownership as narrow as practical.
- Preserve existing loading, empty, error, retry, and navigation semantics.

### TypeScript / API boundaries

- Do not use `any`.
- Use `unknown` with narrowing for genuinely unknown data.
- Prefer narrowing over casts; casts require a verified trust boundary.
- Match request/response schemas, nullability, and enums exactly.
- For HTTP APIs, treat each distinct method + route + relevant version/parameters as a separate operation when its contract differs. Do not reuse a request shape across operations unless their accepted fields and semantics are proven equivalent.
- Compare structured API inputs against the receiving operation's actual runtime schema/parser/validator when available. Do not assume the receiver is a Java/Node backend or uses DTO/whitelist validation; generated TypeScript types and API documentation alone do not prove runtime behavior.
- Keep the request payload limited to the operation's allowed fields; do not spread unrelated form state into a request.

### Data flow

- Do not introduce duplicate requests, fetch waterfalls, or render-loop fetching.
- Preserve cancellation and stale-response behavior.
- Preserve URL, persistence, cache, and back-navigation semantics unless explicitly changed.
- Identify the source of truth and update rule for behavior-significant fields. Where the domain distinguishes the authenticated actor from a record subject, owner, or assignee, do not substitute one identity for another without an explicit contract rule.
- Follow the documented system-of-record, cache, and offline policy for persistent values. Scope state by the context dimensions that actually identify the data, and prevent stale asynchronous results from overwriting a newer context when that risk exists.
- For multi-source action-time values, distinguish absent / present-empty / present-value.
- For mutations that can shrink a filtered/paginated result set, protect page/cursor, selection, and aggregate consistency.

## Defect prevention before coding

Challenge only the failure modes applicable to the task:

| Area | Challenge |
|---|---|
| Interaction | double action, stale response, cancellation, loading/disabled mismatch |
| State | impossible combinations, stale derived state, lost selection |
| Data flow | duplicate request, waterfall, stale cache, mutation/refetch inconsistency |
| Input validation | empty/trimmed input, boundary values, near-valid malformed values, internal whitespace/separators, Unicode/full-width variants, case/normalization behavior, repeated delimiters, and values that pass a shallow parser but violate the intended format |
| Navigation | back-navigation loss, invalid redirect, unsaved-state loss |
| API boundary | request/response, nullability/enum, auth/permission mismatch |
| UI contract | missing/extra element, order, grid/span/wrapping mismatch when design exists |

For any new or changed validator/parser/normalizer, do not stop at obvious-invalid examples. Challenge at least one **near-valid** input that a shallow implementation could incorrectly accept, and one normalization/Unicode boundary when the domain permits them.

Do not duplicate detailed validation rules here; consume the canonical validator/interaction/cross-layer capability.

## Runtime evidence

For frontend changes that affect runtime or user-visible behavior, Chrome DevTools MCP E2E is mandatory after implementation review. Use the configured chrome-devtools MCP to:

```text
reproduce the approved journey
→ inspect DOM/UI state, console, and relevant network requests
→ verify the expected terminal behavior
→ after fixes, repeat the same journey against the final diff
```

Follow the detailed E2E evidence and blocker rules in `testing.md`. If the MCP connection or target environment is unavailable, report BLOCKED; do not claim runtime verification based only on static inspection or unit tests. Skip browser E2E only for changes proven to be documentation/comment/type-only with no possible runtime behavior impact, and record that reason.

## Performance / accessibility

Check only what the touched flow can affect:

- avoidable re-renders or unstable references
- redundant work in hot paths
- duplicate requests / waterfalls
- unnecessary server/client serialization
- shared component API complexity
- semantic controls, labels, keyboard/focus behavior

Use upstream frontend/design skills for deeper performance or UX/a11y guidance when their trigger applies; do not duplicate those rule sets here.

## Done

- [ ] Correct context depth for task risk.
- [ ] Only triggered skills loaded.
- [ ] Public/component/API contracts preserved or explicitly changed.
- [ ] Applicable failure modes challenged before coding.
- [ ] Changed validators/parsers/normalizers include near-valid and normalization boundary cases when applicable.
- [ ] Important invariants/counterexamples mapped to verification or residual risk.
- [ ] Cross-layer contract checked when frontend work crosses an API or other meaningful integration boundary.
- [ ] Each changed structured API operation has a contract-derived input shape and was compared with the actual receiver validation when available.
- [ ] Data provenance, ownership, system-of-record, and omitted/null/empty semantics were checked where relevant.
- [ ] Interaction contract checked for user-visible actions/async flows.
- [ ] Design validator checked when a design reference exists.
- [ ] Relevant runtime/performance/accessibility checks completed.
