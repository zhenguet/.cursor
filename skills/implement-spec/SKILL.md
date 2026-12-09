---
name: implement-spec
description: Implement an approved specification and its linked ticket graph. User-invoked only; preserve the spec scope and require explicit authorization for branch, PR, or issue-tracker mutations.
disable-model-invocation: true
---

# Implement an Approved Spec and Ticket Graph

## Preconditions

1. The user explicitly invokes this workflow.
2. An authoritative spec exists and has been approved. If its scope or acceptance criteria are unresolved, return to planning; do not infer missing product decisions.
3. Read the linked tickets and blocking relationships. Treat them as a task graph, not a flat sequence.
4. Reuse an existing approved plan for the same spec/scope. Preserve its TODOs and progress.
5. Apply `.cursor/AGENTS.md` and `prompts/autonomous-execution.md`. This skill does not replace scope, approval, review, testing, or completion gates.

## Build the task graph

- Identify tickets with all prerequisites satisfied (the frontier).
- Order implementation by vertical slices that produce independently verifiable behavior.
- Keep each ticket mapped to spec requirements and acceptance criteria.
- Record unclear or conflicting ticket/spec requirements as a decision; do not implement around them.

## Execute

Use fresh-context subagents for bounded exploration, independent review, or parallel ticket slices when the runtime actually supports them and the task benefits from isolation. Do not claim background execution when the runtime has no such capability. Keep task ownership and evidence in the approved plan; use context pointers rather than copying large documents into agent messages.

1. Confirm the current repository, branch, working tree, and relevant baseline. For each ticket, preserve its blocking edges and acceptance criteria; never treat the ticket graph as an unordered checklist.
2. Do not create an integration branch, worktree, or ticket branch unless the user explicitly authorizes branch/worktree operations in the current turn.
3. Implement only tickets in the approved spec scope. Use focused tests and repository conventions.
4. Merge completed work only when the user has authorized the relevant branch operation. Otherwise work within the authorized current branch and stop before any merge.
5. Recompute the ready frontier after each completed slice. Start new implementation slices only when their blocking prerequisites are satisfied. Use the existing plan TODO ledger to track progress.
6. Run independent spec/scope and defect/regression reviews, resolve only in-scope findings, and execute required automated/E2E checks.
7. Re-review and retest after corrections. Respect the three-cycle ceiling in `autonomous-execution.md`.

## External tracker and PR operations

- Do not create/update PRs, mark a PR ready, close tickets, change ticket statuses, or add issue links unless explicitly requested.
- A request to implement a spec is not blanket authorization to mutate the issue tracker.
- If tracker updates are part of the requested definition of done, obtain explicit authorization before performing them.

## Completion

Report requirement/ticket coverage, merged or unmerged state, test evidence, unresolved blockers, and next ready tickets. Do not report the whole spec complete while required tickets or verification remain outstanding.
