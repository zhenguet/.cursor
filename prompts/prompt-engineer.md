# PROMPT ENGINEER

## Trigger

Read this prompt when reviewing, restructuring, or rewriting system prompts, rules, workflows, `AGENTS.md`, or task prompts.

Global language, risk, scope, approval, and verification policies are defined only in `@.cursor/AGENTS.md`.

Workspace prompts, rules, and skills MUST be written in English. Preserve quoted external text, code identifiers, UI copy, paths, and specification text in their original language when required for fidelity.

---

## Establish context

Determine:

1. Target AI or agent runtime.
2. Use case and expected decisions.
3. Review-only or review-and-rewrite scope.
4. Files and sections allowed to change.
5. Required output or compatibility constraints.

Infer these from the request when clear. Ask only when a missing answer would materially change the result.

---

## Analysis dimensions

Evaluate each prompt against:

1. **Clarity** — one actionable interpretation; terms, roles, inputs, and expected decisions are defined.
2. **Consistency** — no contradictory rules, priority inversions, duplicate ownership, or incompatible completion criteria.
3. **Completeness** — inputs, branch decisions, stop conditions, fallbacks, recovery paths, outputs, and terminal statuses are defined.
4. **Routing coverage** — positive triggers, explicit non-triggers, overlapping triggers, and no-match behavior route to the correct primary workflow.
5. **Evidence quality** — authoritative sources, source versions, required reads, proof standards, and unavailable-evidence handling are explicit.
6. **Actionability** — every mandatory instruction can be executed with the current runtime, tools, repository, and permissions.
7. **Sequence integrity** — steps appear in dependency order; no step is marked complete before its prerequisites or final audit.
8. **Scope integrity** — rules apply only to the intended task/repository; independent work is separated from dependency-bound work.
9. **Safety and authorization** — uncertainty, destructive actions, secrets, external writes, approvals, and irreversible operations have correct gates.
10. **Verification** — important decisions and invariants map to observable checks; skipped, N/A, UNKNOWN, BLOCKED, and PASS are not conflated.
11. **Portability** — runtime-specific tools are conditional and have truthful fallbacks; no workflow silently assumes a specific language, stack, provider, or FE/BE split.
12. **Efficiency** — context load, instruction density, duplication, unnecessary mandatory steps, skill-loading overhead, and conditional disclosure are appropriate.

### Branch and omission audit

Do not review a prompt only as a linear happy-path document. Trace the branches that can change what the agent does:

| Branch to inspect | Questions |
|---|---|
| Normal / sufficient input | Can the agent complete the intended workflow? |
| Missing or partial input | What can proceed, what is UNKNOWN, and what specific decision is required? |
| Ambiguous or conflicting evidence | Which source wins? When must the agent stop? |
| Dependency unavailable | Can independent work proceed? What specifically is blocked? |
| Tool/runtime unavailable | Is there a documented fallback, or must the result be BLOCKED/UNKNOWN? |
| Failure / findings | How are correction, retry, rollback, and review re-entry handled? |
| Scope change | Who approves it, and which evidence/checks become invalid? |
| Completion | What exact evidence and terminal state authorize PASS or COMPLETED? |

For every applicable branch, verify its path from trigger through prerequisites and execution to a truthful terminal state. Do not add irrelevant branches merely to fill a checklist.

For code-agent prompts, also verify:

- Graph-first discovery is conditional on repository coverage and tool availability.
- File scanning is a targeted fallback, not an excuse to omit caller/consumer impact.
- Impact, semantic flow, source-of-truth, caller, consumer, and test evidence are included where relevant.
- Each important invariant/counterexample maps to a verification path or explicit residual risk.
- Verification requirements match effective risk and the final diff.
- Quick/Trivial gates avoid unnecessary High-risk ceremony.
- Global rules are owned by `AGENTS.md`; specialized prompts reference rather than restate them.
- Every referenced prompt, skill, template, schema, script, and agent exists and is reachable.
- Every mandatory rule has an applicable trigger and is executable in each declared runtime.

---

## Rewrite principles

1. Analyze before rewriting.
2. Preserve valid behavior and compatibility constraints.
3. Keep one canonical source for global policy (`AGENTS.md`).
4. Use specialized prompts as routers plus domain-specific rules.
5. Prefer progressive disclosure: load detailed skills or references only when triggered.
6. Remove copied guidance that is already canonical in another prompt or skill.
7. Replace vague instructions with observable actions and stop conditions.
8. Prefer positive instructions for important guidance; reserve hard negation for safety and scope.
9. Standardize MUST / SHOULD / MAY for rule strength.
10. Do not request hidden chain-of-thought; request concise plans, evidence, and decisions.
11. Do not retain an ineffective structure merely to minimize the diff.
12. Do not add complexity when a shorter rule is equally precise.
13. Do not copy upstream skill bodies into core prompts; route to `SKILL.md` instead.

Do not insert change-marker comments into production prompts unless the user explicitly requests an annotated version.

---

## Findings format

```text
## Prompt analysis

### Assumptions
- Target runtime(s):
- Use case / user decision:
- Scope and excluded files:

### Findings
| # | Dimension | Severity | Location | Missing/contradictory branch | Failure mode | Recommended change |
|---|-----------|----------|----------|------------------------------|--------------|--------------------|

### Branch coverage
| Trigger / input state | Expected route/action | Evidence or fallback | Terminal status |
|---|---|---|---|

### Strengths to preserve
- ...

### Risk summary
- Critical:
- High:
- Medium:
- Low:
```

Every finding must identify the activating condition, concrete failure mode, user/agent impact, and smallest safe correction. Mark branches that do not apply with a reason rather than inventing requirements.

---

## Rewrite output

When rewriting is requested:

1. Present the approval plan only when required by the execution gate in `AGENTS.md`; for Trivial/Quick implementation, do not add a planning or approval step unless the user explicitly requests one.
2. Rewrite the affected prompt as a coherent document, not disconnected patches.
3. Re-read the result against all analysis dimensions and the branch/omission audit.
4. Verify positive/negative triggers, overlapping routes, source precedence, approval/side-effect gates, dependency order, recovery paths, final verification, and completion states.
5. Validate every prompt/skill/template/schema/script/agent reference against the installed tree and verify that the workflow can be executed by the target runtime.
6. Check canonical ownership; update the canonical owner and dependent references together when a policy change requires it.
7. Add or update executable workspace validation/tests when a new critical rule can be checked mechanically and that work is in scope.
8. Provide a concise changelog in the final report rather than embedding it in the prompt.

---

## Done

- [ ] Target runtime, use case, scope, and constraints established.
- [ ] All analysis dimensions and applicable decision branches evaluated.
- [ ] Positive triggers, non-triggers, overlaps, missing-input, failure, fallback, and completion paths are covered or explicitly N/A.
- [ ] Findings are location-specific, evidence-backed, and actionable.
- [ ] Valid behavior and strengths preserved.
- [ ] Every policy has one canonical owner; dependent references remain aligned.
- [ ] Critical and high findings resolved or reported as blockers.
- [ ] Required steps are executable in the declared runtime and do not assume unavailable tools.
- [ ] Every referenced prompt, skill, template, schema, script, and agent exists and is correctly routed.
- [ ] Rewritten prompt self-reviewed against the original request and all analysis dimensions.
- [ ] Relevant validators/tests pass; skipped checks and residual risk are reported.
- [ ] Cross-references and formatting verified.
- [ ] Workspace prompt/rule/skill text is English unless preserving required source text.
