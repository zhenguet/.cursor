# CONTEXT MANAGEMENT

## Trigger

Load this prompt for multi-phase, multi-repository, High-risk, graph-enabled, or context-heavy tasks, or when repeated reads, long raw outputs, or stale exploration begin to bloat context. Skip it for Trivial/Quick tasks unless a trigger appears.

This prompt owns detailed context budgeting, retention, handoff, graph-assisted discovery, and context-efficient evidence collection. Global risk, scope, and approval remain in AGENTS.md.

## Read-before-load

Before opening a prompt, skill, reference, peer, or tool guide, check:

1. Is its trigger active?
2. Is it needed for the next decision?
3. Is the same policy already available from a canonical owner?
4. Was it already read during this task?

Do not load or reread material that does not change the next decision.

## Read-depth

- Read AGENTS.md once per task; reread only if it changed.
- Read each selected primary workflow and skill once; reread only after a change or when a missing dependency is discovered.
- Prefer targeted line/symbol reads when the decision does not require a full file.
- Escalate depth based on evidence, not habit.

| Risk / mode | Minimum inspection |
|---|---|
| Trivial | Affected region and immediate context |
| Quick | Target file and direct caller/symbol |
| Standard | Full target, direct flow, relevant callers/consumers, and one useful structural peer |
| High | Full target and execution flow, affected callers/consumers, contracts/tests, plus runtime/data evidence when required |
| REVIEW / PLAN | Only enough source to establish the requested finding or plan |

A task may expand its read set when evidence reveals broader impact. Do not inspect unrelated modules for completeness.

## Task context targets

| Task | Context set |
|---|---|
| Trivial | AGENTS + affected code + triggered skill |
| Quick | AGENTS + target + direct caller/peer when needed |
| Standard FE | AGENTS + reference-crosscheck + frontend + applicable approved-plan prompts |
| Standard BE | AGENTS + reference-crosscheck + one backend prompt + applicable approved-plan prompts |
| Approved Quick/Trivial plan | AGENTS + concise reference/domain context + autonomous-execution + review + testing |
| UI design implementation | AGENTS + frontend + ui-design-to-code + applicable approved-plan prompts |
| FE/BE mutation | AGENTS + domain prompt + cross-layer-contract + relevant UI/BE skill |
| Project initialization | AGENTS + selected init orchestrator and only the triggered child workflows |
| Review-only | AGENTS + one review workflow + evidence needed for findings |

For approved plans, load autonomous-execution, review-output-baseline, and testing regardless of the primary domain. Add security-baseline only when security scope requires it. These are targets, not hard token limits.

## Context lifecycle

Optimize context across the task, not only at individual reads.

- Retain concise decisions, requirements, constraints, invariants, files/symbols, risks, and unknowns.
- Treat raw tool output, repeated logs, exploratory alternatives, and superseded history as disposable once they no longer affect the next decision.
- At phase boundaries or when bloat appears, update one existing Decision summary with the information still needed.
- Compress when prior decisions still matter; clear when repository state plus the Decision summary can safely reconstruct the next phase.
- After clearing, do not reload full conversation history or prompt bodies merely to regain familiarity.

Use this handoff:

```text
Decision summary
- Goal:
- Requirements / constraints:
- Files / symbols:
- Contracts / invariants:
- Skills loaded:
- Risks:
- Unknowns / next decision:
```

Do not create a second summary artifact merely to record discarded context.

## Graph and symbol discovery

When graphify-out/graph.json exists at the workspace root and the task touches shared, public, behavior-changing, or High-risk code:

1. Use graphify query / path or graph MCP operations for feature, caller, callee, and blast-radius discovery.
2. Use targeted search/read when the graph is missing, stale, or does not cover docs, configuration, or other non-code assets.
3. Run every graphify CLI command from the TMV workspace root only. Never run it from child directories.
4. Refresh the graph only when graph discovery was used and the graph is an actively maintained workspace artifact. Confirm the repository's documented update command before running it.
5. Treat graph refresh as a generated-artifact update, not permission for broader cleanup:
   - inspect the resulting diff immediately;
   - keep only graph changes required by the repository's graph workflow;
   - do not stage or commit generated graph output automatically;
   - do not let graph refresh modify application source or unrelated files;
   - if the command is unavailable, fails, or creates broad unrelated churn, stop the refresh and report the graph as stale/UNKNOWN rather than attempting speculative repairs.

For symbol reads after graph orientation, use an installed memory/search tool only when it is available in the current runtime and improves evidence retrieval. Tool names and capabilities are runtime-specific; do not assume Claude-only tools exist in Cursor, Codex, or another agent. MCP availability is never mandatory.

## Evidence efficiency

Prefer direct callers/consumers and evidence that can change an implementation decision. Use the appropriate browser/database MCP when runtime or data evidence matters. If unavailable, use a reliable documented fallback; otherwise report UNKNOWN and the residual risk.

Do not loop on one evidence sub-question. After repeated attempts stop narrowing the answer, stop and report UNKNOWN.
