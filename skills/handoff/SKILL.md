---
name: handoff
description: Create a concise, portable handoff summary so another session or agent can continue work without re-reading the full conversation.
argument-hint: "What should the next session focus on?"
disable-model-invocation: true
---

# Session Handoff

Create one Markdown handoff file in the operating system's temporary directory (`$TMPDIR`, otherwise `/tmp`; use `%TEMP%` on Windows). Do not save temporary handoff notes inside the repository unless the user explicitly asks.

## Snapshot freshness

Start the document with the exact creation date and time in ISO 8601 format, including the timezone. State that repository, branch, pull-request, issue, and deployment facts are a snapshot taken at that time and must be rechecked before the next agent acts.

## Collect

Use the current conversation and verified workspace state. Do not guess or recreate details that are not available.

Include only information the next session needs:

1. **Goal and user intent** — requested outcome and relevant constraints.
2. **Current status** — completed, in progress, blocked, or awaiting approval.
3. **Authoritative pointers** — spec, issue, approved plan, docs, PR, commit, or file paths. Link to existing artifacts rather than copying them.
4. **Scope boundary** — approved in-scope requirements and explicit out-of-scope items.
5. **Implementation state** — changed files and important symbols, with a short explanation of the current design.
6. **Verification** — exact commands/checks and actual results; distinguish PASS, FAIL, NOT RUN, and BLOCKED.
7. **Git/worktree state** — current branch, base/head when known, staged/unstaged/untracked files, and any in-progress merge/rebase. Never assume a clean tree.
8. **Next actions** — the next concrete step, dependency, or decision.
9. **Suggested skills** — only skill names whose triggers match the next task.

## Safety

- Redact tokens, passwords, API keys, connection strings, private keys, and unnecessary personal data. Do not include `.env` contents.
- Preserve unresolved decisions and uncertainty; do not turn assumptions into facts.
- Do not duplicate content already stored in a plan, spec, ADR, issue, commit, or diff.
- Do not commit, upload, or share the handoff file unless explicitly requested.
- Do not claim to launch a background agent. This skill creates the handoff artifact only.

## Final response

Return the handoff file path and a brief statement of the current status and most important next step.
