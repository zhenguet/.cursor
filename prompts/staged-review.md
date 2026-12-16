# STAGED REVIEW

## Trigger

Read when reviewing staged changes against an originating requirement.

Global scope, risk, approval, safety, Git permissions, and verification policy live in `@.cursor/AGENTS.md`. Detailed graph/context discovery lives in `context-management.md`; reference evidence workflow lives in `reference-crosscheck.md`; findings, severity, and review output live in `review-output-baseline.md`.

## Conditional dependencies

- `review-output-baseline.md` — always.
- Applicable domain prompt — only for changed code boundaries.
- `review-multi-source-state.md` — only when the same logical field is assembled from multiple sources at an action boundary.
- `state-control-flow.md` — when changed behavior uses state/effects/watchers, callbacks/events, async work, refresh/retry, subscriptions, timers, jobs, or resource lifecycle.
- `codex-connector-review.md` — only for explicit high-intensity/connector-parity review.

Do not load another review path unless the current task requires it.

## Evidence gate

### Pin the review snapshot

Before reading changed code, establish exactly which snapshot the user asked to review:

| Review intent | Required diff |
|---|---|
| Staged changes | `git diff --cached` plus staged file list |
| Working-tree / WIP | staged + unstaged diffs and untracked files |
| Branch / PR | full commit range from the merge-base with the selected base |
| Single commit | commit diff against its parent |
| Selected files | those files plus relevant callers/consumers; label the review as partial |

Do not silently review only staged changes when the request is for a branch, PR, or WIP review. Do not include unrelated local changes in a deliberately staged-only review; report them separately only when they affect confidence in the requested snapshot.

Record the resolved base/head refs, commit range, included untracked files, and any excluded changes. Confirm the selected diff is non-empty and belongs to the requested target.

### Establish evidence

1. Actual staged/selected diff and commit list.
2. User request, originating requirement, and spec when available.
3. Relevant pre-change context.
4. Impacted flows/callers/consumers for shared/public changes.
5. Existing tests for changed high-risk behavior.
6. Risk-matched verification results.

A missing formal spec does not block a standards/regression review; mark spec coverage `NOT AVAILABLE` and do not infer product requirements. Missing material evidence is `UNKNOWN`; unresolved high-impact unknowns block approval.

## Review passes

### Requirement mapping

Map each requirement to diff evidence. Mark Done / Partial / Missing.

### End-to-end flow integrity

For each changed behavior that crosses a boundary, trace:

```
trigger → handler → arguments → transformation → consumer → terminal outcome
```

Check:

- required downstream context is preserved
- behavior-significant inputs are consumed
- distinct semantic intents/resources/actions do not collapse accidentally
- the actual consumer contract and preconditions are satisfied
- the visible action performs the advertised operation
- paired operations preserve entity/resource identity when applicable

Use at least one applicable counterexample: missing context, ignored input, stale/default value, semantic collapse, wrong target/resource, incomplete destination state, or non-functional visible action.


Challenge applicable cases:

- empty/null/invalid/boundary input
- dependency timeout/4xx/5xx
- permission mismatch
- double action/stale response/concurrency
- mutation then refetch after result-set shrink
- serialization/parsing/round-trip
- producer/consumer contract mismatch

### Invariant falsification

Use `review-output-baseline.md` for high-risk invariant/counterexample analysis.

### Impact

For shared modules, schemas, types, or APIs, inspect callers/consumers and changed assumptions outside the staged files.

### Verification

Run risk-matched checks and record results, skips, and residual risk.

### Self-challenge

Re-read the riskiest changed flow:

- What serious defect could still be hidden?
- Which important invariant remains unchallenged?
- Did the review test global failure modes or only the happy path?

## Output

Follow `review-output-baseline.md`; add only:

```text
## Staged review

### Requirement coverage
| Requirement | Status | Evidence |
|-------------|--------|----------|

### Out-of-scope changes
...

### Verification
- Commands:
- Results:
- Skipped checks + residual risk:

### Verdict
Approved | Approved with notes | Needs revision

### Change summary
...
```

Verdict follows the canonical review baseline and unresolved material risk rules.

## Done

- [ ] Requirement and selected diff read.
- [ ] Evidence gate completed or unknowns recorded.
- [ ] Failure analysis completed.
- [ ] End-to-end flow integrity checked for changed boundary-crossing behaviors.
- [ ] High-risk invariants challenged.
- [ ] Shared/public impact checked.
- [ ] Verification evidence supports the verdict.
