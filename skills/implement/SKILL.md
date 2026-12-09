---
name: implement
description: Execute an explicitly requested implementation from an authoritative spec, approved plan, or issue. Use only when the user invokes this workflow; respect the workspace approval and scope gates.
disable-model-invocation: true
---

# Implement an Approved Task

This is a user-invoked entry workflow, not permission to bypass workspace policy.

## Entry checks

1. Identify the authoritative request, issue/spec, repository, and target branch. If the user supplied a ticket reference, fetch the ticket and its linked spec when available, and state the ticket title before implementation. Resolve ambiguous references from repository/tracker evidence before asking.
2. Search for an existing plan by task ID and scope. Reuse it and continue its unchecked TODOs; never create a duplicate plan for the same scope.
3. Follow `.cursor/AGENTS.md` for risk classification, scope, and approval. Standard/High work and explicitly requested plans require approval before implementation.
4. If the plan is `AWAITING_APPROVAL`, stop and present it. If `BLOCKED`, resolve the blocker. If `COMPLETED`, do not rerun the same scope.
5. For approved plan work, load `prompts/autonomous-execution.md`, `prompts/review-output-baseline.md`, and `prompts/testing.md`. These own the TODO lifecycle, independent reviews, cycle limits, and completion gate.

## Implementation

1. Convert each acceptance criterion into an observable requirement and map changes/tests to it.
2. Inspect the target path, direct callers/consumers, relevant contracts/tests, and only the peers needed to resolve a decision.
3. Implement the smallest change that satisfies approved requirements. Do not include adjacent cleanup or speculative enhancements.
4. Use `tdd` when test-first is requested or a clear test-first seam exists; establish test seams before implementation when they are already agreed.
5. Run typecheck/build and focused tests regularly where the repository supports them; run the appropriate full required suite at the end. For approved plans, follow the full review/fix/test lifecycle and tick the existing plan immediately after each item is actually complete.
6. Run the applicable code review after implementation and corrections. Review the final diff against the spec and report out-of-scope findings separately.

## Git and external side effects

- Do not create or switch branches, create worktrees, commit, push, rewrite history, or create/update PRs unless the user explicitly authorizes that action in the current turn.
- Do not close tickets, change issue states, or write to external trackers unless explicitly requested.
- Do not interpret invocation of this skill as blanket authorization for those side effects.

## Completion report

Report changed files, requirement coverage, actual checks and results, unresolved findings, blockers, and residual risk. Never claim completion when required checks have not passed.
