---
name: resolving-merge-conflicts
description: Resolve an active Git merge or rebase conflict safely while preserving both sides' intent. Use when the working tree contains unmerged paths or the user explicitly asks to resolve a conflict.
---

# Resolving Merge Conflicts

## Safety boundary

- Follow `.cursor/AGENTS.md` for scope and Git authorization. A request to resolve conflicts authorizes conflict resolution, **not** an automatic commit, push, branch switch, history rewrite, or PR action.
- Never run `git merge --abort`, `git rebase --abort`, `git reset`, or a force command as an automatic recovery. Explain the consequence and get explicit approval before abandoning or rewriting work.
- Do not run `git merge --continue` or `git rebase --continue` unless the user explicitly asked to finish the merge/rebase in this turn.
- Never assume one side is correct for every hunk.

## Workflow

1. **Establish state.** Run `git status --short --branch`, inspect the merge/rebase state, list unmerged paths, and preserve pre-existing staged/unstaged changes. Do not switch branches.
2. **Identify intent.** For each conflicted file, inspect the base, ours, theirs, related commits, and relevant task/spec context. Determine what each side was trying to achieve.
3. **Resolve per hunk.** Preserve compatible intent from both sides. Where behavior conflicts, follow the user's current goal and authoritative contract. Do not invent behavior or perform unrelated cleanup.
4. **Inspect the result.** Review the complete resolved file, not only conflict markers. Search all conflict markers and confirm no required changes were dropped.
5. **Verify.** Run the narrowest relevant tests/checks, then broader required checks according to the risk. Report tests that could not be run.
6. **Mark resolved.** When the user asked to resolve the conflict, stage only the files whose conflicts have actually been resolved, after checking their full diff. Do not stage unrelated changes.
7. **Stop at the boundary.** Report that conflicts are resolved and checks performed. Leave commit and merge/rebase continuation to the user unless explicitly authorized in the current turn.

## Conflict ledger

For multi-file conflicts, track:

| File | Conflict intent | Resolution | Verification |
|---|---|---|---|
| path | ours / theirs / shared | decision and reason | check or N/A |

## Completion

A conflict-resolution task is complete only when no unmerged paths remain, the resolved diff contains no unintended changes, and required checks pass. If intent cannot be established safely, stop and ask for the specific decision.
