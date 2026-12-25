# Skill Inventory

## Purpose

This file is the maintainability inventory for `.cursor/skills/` after upstream syncs and curated security-skill additions.

It answers three questions:

1. Is the skill reachable from the current `.cursor` workflows?
2. Is it relevant to software development?
3. Should it be auto-routed, conditionally routed, or kept manual-only?

This is **inventory/reference material**, not the routing policy source. `prompts/skill-routing.md` owns skill selection; `AGENTS.md` owns global safety, risk, scope, and approval.

## Status definitions

The canonical status vocabulary and invocation rules live in `prompts/skill-routing.md`:

| Status | Meaning |
|---|---|
| `CORE` | Recurring engineering capability, loaded only when its trigger matches |
| `CONDITIONAL` | Specialized capability loaded only for a defined task signal |
| `MANUAL` | User-invoked workflow; never auto-run |
| `DELEGATOR` | Intentionally small wrapper that calls another skill |
| `TOOL-SPECIFIC` | Depends on a named runtime such as Claude Code |
| `NON-CORE` | Specialized utility outside normal software implementation |
| `GUARDED` | Contains side effects or conflicting defaults; requires the AGENTS.md safety gate |

`Not auto-routed` does not mean missing or empty. A skill can be manual, conditional, tool-specific, non-core, or a deliberate delegator.

## Current routing / usage inventory

### Core engineering — routed or conditional

| Skill | Status | Software relevance | Current entry point / use |
|---|---|---|---|
| `backend-contract-validation` | CORE | High | `backend.md`, `backend-node.md` |
| `backend-state-transition` | CORE | High | `backend.md`, `backend-node.md` |
| `accessibility-engineering` | CONDITIONAL | High | Existing UI WCAG/accessibility audit and remediation |
| `browser-testing-with-devtools` | CONDITIONAL | High | Browser runtime evidence via configured Chrome DevTools MCP |
| `code-review` | CORE | High | `prompts/skill-routing.md`; Spec/Standards plus correctness, architecture, security, performance, and verification lenses |
| `code-simplification` | CONDITIONAL | High | Explicit behavior-preserving simplification/refactor |
| `codebase-design` | CONDITIONAL | High | `prompts/skill-routing.md`; `refactor.md` when boundary design changes |
| `deprecation-and-migration` | CONDITIONAL | High | Explicit compatibility, API, system, or schema migration |
| `cross-layer-contract` | CORE | High | `reference-crosscheck.md`, frontend/backend prompts, autonomous reviewers, and integration-boundary tests; API, RPC, events, files/CLI, persistence adapters, producer/consumer compatibility, and conditional data ownership |
| `diagnosing-bugs` | CORE | High | `prompts/skill-routing.md` hard bug/regression trigger |
| `domain-modeling` | CONDITIONAL | High | `prompts/skill-routing.md` and domain clarification workflows |
| `documentation-and-adrs` | CONDITIONAL | High | Project docs, API docs, ADRs, changelogs, documentation drift |
| `improve-codebase-architecture` | MANUAL | High | Explicit architecture scan; invokes only after the user selects work |
| `observability-and-instrumentation` | CONDITIONAL | High | Explicit telemetry, alerting, or operational diagnostics work |
| `performance-optimization` | CONDITIONAL | High | Measured bottleneck; profile before changes |
| `source-driven-development` | CONDITIONAL | High | Version-sensitive framework/API behavior; official docs verification |
| `tdd` | CONDITIONAL | High | `prompts/skill-routing.md`, `testing.md` when test-first |
| `ui-design-to-code` | CONDITIONAL | High | UI design workflow; mandatory row-by-row Markdown wireframe, per-item width ratios, and evidence-backed project component mapping |
| `ui-design-validator` | CONDITIONAL | High | UI design workflow |
| `ui-interaction-contract` | CORE | High | FE/UI interaction workflows |
| `ui-ux-pro-max` | CONDITIONAL | High | FE design/UX decision when its trigger matches |
| `vercel-composition-patterns` | CONDITIONAL | High for React | `frontend-vercel-skills.md` |
| `vercel-react-best-practices` | CONDITIONAL | High for React/Next | `frontend-vercel-skills.md` |
| `vercel-react-native-skills` | CONDITIONAL | High for React Native | `frontend-vercel-skills.md` |
| `vercel-react-view-transitions` | CONDITIONAL | High for React/Next motion | `frontend-vercel-skills.md`, `animation-checklist.md` |
| `web-design-guidelines` | CONDITIONAL | High for web UX/a11y | `frontend-vercel-skills.md` |
| `vercel-optimize` | MANUAL | High for deployed Vercel audits | `vercel-optimize.md` |
| `ci-cd-and-automation` | GUARDED | High | Explicit CI/workflow/pipeline changes; deploy and external side effects separately gated |
| `deploy-to-vercel` | GUARDED | High for deployment | Explicit deployment request; Git push remains separately gated |
| `vercel-cli-with-tokens` | GUARDED | High for Vercel auth/setup | Explicit setup; token values must never be printed or requested in chat |
| `setup-ts-deep-modules` | MANUAL | High for TypeScript architecture | Explicit deep-module/package-boundary setup |
| `shipping-and-launch` | MANUAL | High | Explicit release-readiness, rollout, or rollback planning; no deploy authorization |
| `resolving-merge-conflicts` | GUARDED | High | Resolve only; no automatic abort, commit, or rebase continuation |
| `setup-pre-commit` | GUARDED | High | Explicit setup; verify without creating a commit |
| `migrate-to-shoehorn` | CONDITIONAL | Medium/High | Explicit migration task |

### Security — curated upstream-derived skills

These skills were selected from high-signal public security skill repositories and adapted into local Cursor-compatible skills. They are **conditional**, not globally loaded.

| Skill | Status | Source | Trigger |
|---|---|---|---|
| `trailofbits-sharp-edges` | CONDITIONAL | Trail of Bits `sharp-edges` | Security-sensitive API/configuration design, dangerous defaults, fail-open behavior |
| `trailofbits-variant-analysis` | CONDITIONAL | Trail of Bits `variant-analysis` | Confirmed vulnerability/logic bug; search for equivalent root-cause variants |
| `anthropic-devsecops-security-scanning` | CONDITIONAL | Anthropic-Cybersecurity-Skills `implementing-devsecops-security-scanning` | CI/CD security gates, SAST/SCA/secrets/container/IaC/DAST |
| `anthropic-malicious-npm-package-triage` | CONDITIONAL | Anthropic-Cybersecurity-Skills `detecting-malicious-npm-packages` | npm dependency vetting or suspected malicious package |
| `anthropic-opa-policy-as-code` | CONDITIONAL | Anthropic-Cybersecurity-Skills `implementing-policy-as-code-with-open-policy-agent` | OPA/Gatekeeper policy enforcement for Kubernetes/IaC/CI/CD |

### Planning / product / repository operations

| Skill | Status | Software relevance | Use |
|---|---|---|---|
| `prototype` | CONDITIONAL | High | Prototype UI/state/logic to answer a design question |
| `research` | CONDITIONAL | High | Primary-source research in the current session with citations |
| `to-spec` | MANUAL | High | Turn discussion into an implementation spec |
| `to-tickets` | MANUAL | High | Break approved work into tracer-bullet tickets |
| `implement-spec` | GUARDED | High | User-invoked ticket-graph execution; branch, merge, PR, and tracker writes require explicit authorization |
| `pr` | MANUAL | High | Draft PR body from a fixed template |
| `retro` | MANUAL | Medium/High | Session retrospective for agent-environment improvements |
| `triage` | MANUAL | High | Issue/PR triage and agent-ready briefs |
| `wayfinder` | MANUAL | High | Very large multi-session engineering planning |
| `grill-me` | DELEGATOR | Medium/High | Clarify and challenge plans/decisions |
| `grill-with-docs` | DELEGATOR | Medium/High | Plan interrogation with documentation context |
| `grilling` | CONDITIONAL | Medium/High | User asks to challenge a plan or decision |
| `handoff` | MANUAL | Medium | Portable handoff file with verified state and next steps |
| `chief-of-staff` | NON-CORE | Medium | Long-running multi-subagent coordination; user-invoked only |

### Runtime / toolchain / platform — software-relevant but specialized

| Skill | Status | Software relevance | Use |
|---|---|---|---|
| `setup-matt-pocock-skills` | MANUAL | Medium | Install/configure the upstream skill collection |
| `wizard` | MANUAL | High | Credentials, infrastructure, third-party setup, one-off cutover/migration |
| `git-guardrails-claude-code` | TOOL-SPECIFIC | Medium | Claude Code-specific Git hooks; not a Cursor core workflow |
| `claude-handoff` | TOOL-SPECIFIC | Medium | Claude Code background-agent handoff only |

### Communication, educational, writing, and meta skills

| Skill | Status | Software relevance | Reason |
|---|---|---|---|
| `ask-matt` | NON-CORE | Low/Medium | External expert/persona consultation rather than engineering capability |
| `caveman` | CORE | Low | Required workspace communication mode for chat; not applied to persisted artifacts |
| `loop-me` | NON-CORE | Low/Medium | Generic process loop rather than software-specific capability |
| `scaffold-exercises` | CONDITIONAL | Medium | Only when scaffolding coding exercises/course material |
| `teach` | NON-CORE | Medium | Teaching/learning workflow |
| `to-questionnaire` | NON-CORE | Medium | Requirements/questionnaire workflow; useful in product discovery but not implementation core |
| `wait-what` | NON-CORE | Unknown until task signal | Meta/interaction utility; not part of normal software routing |
| `writing-beats` | NON-CORE | Low | Long-form writing workflow |
| `writing-for-agents` | CONDITIONAL | Medium | Author/edit agent instructions, prompts, skills, or CLAUDE.md |
| `writing-fragments` | NON-CORE | Low | Writing fragments |
| `writing-guidelines` | CONDITIONAL | Medium | Explicit prose/documentation style audit |
| `writing-shape` | NON-CORE | Low/Medium | Writing structure |
| `implement` | GUARDED | High | User-invoked implementation entry; rewritten to obey approved-plan and explicit Git-write policy |

## Content completeness audit

The current tree contains **71 skill directories and 71 `SKILL.md` files**. No skill directory is missing its entry file. A file that is not auto-routed is not necessarily empty or incomplete.

Short entries are intentional only when their role is narrow:

| Skill | Current role | Why it stays short |
|---|---|---|
| `grill-me` | DELEGATOR | Calls the full `grilling` interview workflow |
| `grill-with-docs` | DELEGATOR | Calls `grilling` and `domain-modeling`; avoids duplicating their procedures |
| `wait-what` | NON-CORE command | A one-shot request to re-explain a previous answer, not a multi-step engineering workflow |

The following entries were strengthened because their previous content was too thin, relied on unavailable background execution, or contained unsafe defaults:

| Skill | Problem addressed |
|---|---|
| `research` | Replaced assumed background-agent delegation with a synchronous, primary-source research workflow and evidence table |
| `resolving-merge-conflicts` | Removed unconditional abort/continue/commit behavior; added conflict-intent and verification steps |
| `handoff` | Added verified workspace state, scope, checks, Git state, redaction, and next-action structure |
| `implement` | Aligned implementation with approved-plan, scope, review/test, and Git authorization gates |
| `implement-spec` | Gated branch/worktree, PR, merge, and external tracker mutations |
| `setup-pre-commit` | Removed automatic commit; verification no longer needs to create one |
| `vercel-cli-with-tokens` | Prevented token output and added explicit approval for project/environment/billing mutations |

Do not inflate deliberate wrappers or command skills just to meet a file-size target. Enrich skills when they lack an executable workflow, evidence rules, safety boundaries, or completion criteria.

## Upstream freshness

Upstream-origin skills are tracked in [`docs/skill-upstream-lock.json`](skill-upstream-lock.json). The lock records the repository commit, source path, local path, license family, and sync state for each skill.

The existing upstream pins below were last refreshed on **2026-12-09**. Addy Osmani's repository was separately checked and pinned on **2026-12-25** (see the comparison section).

UI/UX Pro Max is distributed here as the extracted skill subtree, not as its full upstream repository. Five upstream test modules require repository-root refresh/evaluator scripts, source snapshots, or both plugin and CLI install trees; only checks that need those absent assets are skipped in standalone installs. Quick Reference assertions validate the packaged local reference file. The remaining skill-local tests and catalog validator still run in CI.

| Source repository | Pinned commit | Refresh result |
|---|---|---|
| [mattpocock/skills](https://github.com/mattpocock/skills) | `9169c92c5e536f285f006f878095963b4afc675e` | Updated changed upstream files; preserved workspace adaptations for handoff, implement, implement-spec, research, and setup-pre-commit |
| [vercel-labs/agent-skills](https://github.com/vercel-labs/agent-skills) | `5a37a6329fbad3666c3207392a6a7c0110e92efb` | Updated deploy-to-vercel, React View Transitions, and Web Design Guidelines; preserved guarded token workflow |
| [trailofbits/skills](https://github.com/trailofbits/skills) | `149d7b21f4067765b82e67029730b42d228ef4b4` | Updated both security skill bodies; supporting references/resources matched the pinned source |
| [mukul975/Anthropic-Cybersecurity-Skills](https://github.com/mukul975/Anthropic-Cybersecurity-Skills) | `54a798831d2266a3ca61ce68a7acb80b81160d57` | Restored missing DevSecOps and OPA dependencies; source is a community repository, not the official Anthropic skills repository |
| [nextlevelbuilder/ui-ux-pro-max-skill](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) | `9ea32acb021f2a8cc1389cc941f9219c75d16e8e` | Synced stale skill guidance, catalogs, search/design scripts, and missing test coverage |

### Sync status semantics

- `synced`: files were copied from the pinned source revision, with only required local naming/provenance metadata retained.
- `verified-current`: local source files already matched the pinned upstream tree.
- `workspace-adapted`: upstream content is retained with documented workspace-specific naming/provenance, routing, safety/approval, or runtime-integration changes.
- `partially-synced`: all mapped upstream files were checked/synced; workspace-only supporting content remains.

Do not replace a `workspace-adapted` skill wholesale with upstream content. In particular, Vercel token handling and deployment, implementation, research, handoff, and pre-commit workflows contain intentional workspace guardrails. These adaptations are not upstream verbatim copies.

## Missing / stale routing discovered during sync review

The previous `AGENTS.md` referenced skill names that no longer exist in the synced `skills/` tree:

```text
design-an-interface
to-prd
to-issues
```

Those references have been removed from canonical routing. Use the currently installed equivalents such as `codebase-design`, `to-spec`, and `to-tickets` when their task signals apply.

## Upstream-derived skill policy

Security skills imported from public repositories are **curated, not blindly copied**.

- Preserve the upstream source URL and license information in the local skill frontmatter.
- Keep workspace-specific routing in `prompts/` and `security-baseline.md`.
- Do not make upstream-derived skills globally active merely because they exist.
- Prefer general security capabilities over one-off exploit catalogs.
- Review imported skills for unsafe commands, unsupported assumptions, and missing dependencies before routing them.
- If a future upstream skill requires supporting files/scripts, import the complete required dependency set or create a deliberate local adaptation; do not leave broken references.

## Maintenance rule

After every upstream skill sync or security-skill addition:

1. Refresh this inventory from the current `skills/` tree.
2. Check `AGENTS.md` and `prompts/` for broken skill references.
3. Use the status vocabulary in `prompts/skill-routing.md`; do not infer that an unrouted skill is empty or broken.
4. Do not modify third-party skills merely to make routing pass.
5. Resolve routing drift in `AGENTS.md` / `prompts/`, not inside upstream-derived skills.
6. For local adaptations, preserve source attribution and document what was intentionally omitted or changed.

Routing authority is `prompts/skill-routing.md`. This inventory records the installed tree, completeness findings, and provenance; do not copy its whole table into `AGENTS.md`.


### UI design Markdown extraction contract

`ui-design-to-code` now requires a structured Markdown UI breakdown for every supplied screenshot/Figma/mockup. The breakdown enumerates each visual row and control, records per-item width fractions/percentages/grid spans (including non-12-column layouts), and maps semantic controls to exact project components/import paths/verified props using repository evidence. The reusable template lives at `skills/ui-design-to-code/references/markdown-design-spec.template.md`; planning prompts require this breakdown inside the approved UI plan.


## Addy Osmani `agent-skills` comparison

Audit date: **2026-12-25**. Source: [addyosmani/agent-skills](https://github.com/addyosmani/agent-skills), pinned at `702dac3bb2282d8c88c003acb15070e21331cd08` (MIT). The source currently exposes 26 skills; the comparison below accounts for all 26. Ten distinct capabilities were added as workspace-adapted skills. Overlapping capabilities were consolidated into existing workspace files rather than copied as duplicate skill directories.

### Added as standalone skills

| Upstream skill | Local path | Status / reason |
|---|---|---|
| `accessibility-engineering` | `skills/accessibility-engineering` | CONDITIONAL — dedicated WCAG 2.2 AA audit workflow, keyboard/screen-reader checks, pinned audit helper and checklist. |
| `browser-testing-with-devtools` | `skills/browser-testing-with-devtools` | CONDITIONAL — concrete Chrome DevTools MCP runtime workflow and browser-content security boundaries. |
| `ci-cd-and-automation` | `skills/ci-cd-and-automation` | GUARDED — CI quality gates and pipeline automation, distinct from security scanning. |
| `code-simplification` | `skills/code-simplification` | CONDITIONAL — behavior-preserving simplification/refactoring, bounded to requested scope. |
| `deprecation-and-migration` | `skills/deprecation-and-migration` | CONDITIONAL — consumer-aware deprecation and expand/migrate/contract schema migrations. |
| `documentation-and-adrs` | `skills/documentation-and-adrs` | CONDITIONAL — documentation lifecycle, ADRs, public API docs, changelog and drift review. |
| `observability-and-instrumentation` | `skills/observability-and-instrumentation` | CONDITIONAL — logging, metrics, tracing, alerting and telemetry verification. |
| `performance-optimization` | `skills/performance-optimization` | CONDITIONAL — evidence-led, cross-stack performance work beyond the existing Vercel/React-specific skills. |
| `shipping-and-launch` | `skills/shipping-and-launch` | MANUAL — production readiness and rollout planning, with deploy/release actions explicitly gated. |
| `source-driven-development` | `skills/source-driven-development` | CONDITIONAL — version-aware implementation grounded in official documentation. |

### Consolidated into existing workspace workflows

| Upstream skill | Keep/use instead | Consolidation decision |
|---|---|---|
| `api-and-interface-design` | `cross-layer-contract`, `backend-contract-validation` | Existing contract audit is broader; stable API design, additive compatibility, validation and idempotency guidance were added there. |
| `code-review-and-quality` | `code-review`, `agents/spec-scope-reviewer.md`, `agents/defect-regression-reviewer.md` | Keep the workspace's independent Spec/Standards review axes; add correctness, simplicity, architecture, security, performance and verification lenses without reranking findings. |
| `context-engineering` | `prompts/context-management.md`, `AGENTS.md` | Existing context budget, read-depth and lifecycle rules are more tailored; no duplicate skill. |
| `debugging-and-error-recovery` | `diagnosing-bugs` | Existing tight feedback-loop workflow is stronger; add stop-the-line, regression localization and safe `git bisect` guidance. |
| `frontend-ui-engineering` | `prompts/frontend.md`, `ui-design-to-code`, `ui-ux-pro-max`, `web-design-guidelines` | Existing frontend workflows already separate implementation, design reproduction, visual direction and web audits. |
| `git-workflow-and-versioning` | `AGENTS.md`, `rules/agents-workflow.mdc`, `git-guardrails-claude-code`, `pr` | Local approval rules for branch, commit, push, PR and merge take precedence; no second generic Git policy. |
| `incremental-implementation` | `prompts/autonomous-execution.md`, `implement`, `implement-spec` | Existing approved-plan lifecycle and TODO/checkpoint execution already require scoped, verifiable steps. |
| `interview-me` | `grilling`, `grill-me`, `grill-with-docs` | Existing user-invoked clarification flow is retained; do not force one-question-at-a-time interviews on clear tasks. |
| `planning-and-task-breakdown` | `agents/plan-completeness-reviewer.md`, `prompts/reference-crosscheck.md`, `prompts/autonomous-execution.md`, `wayfinder` | Existing Jira/spec traceability and plan approval are authoritative; dependency graph, vertical slices, task sizing and checkpoints are incorporated as planning techniques, not default file paths. |
| `security-and-hardening` | `prompts/security-baseline.md`, `trailofbits-sharp-edges`, `trailofbits-variant-analysis`, Anthropic security skills | Existing threat/footgun and specialist scanning skills are more targeted; avoid a duplicative umbrella security skill. |
| `spec-driven-development` | `to-spec`, `implement-spec`, `prompts/requirement-traceability.md` | Do not impose upstream's `tasks/plan.md` / `tasks/todo.md` convention or extra spec gates when the project uses Jira and approved specs. |
| `test-driven-development` | `tdd`, `prompts/testing.md` | Add test-quality, prove-it regression and test-level selection guidance; keep TDD conditional rather than mandatory for trivial/docs-only changes. |
| `using-agent-skills` | `prompts/skill-routing.md`, this inventory | Existing routing and status model already serve as the meta-skill. |

### Not imported as separate workflows

| Upstream skill | Decision |
|---|---|
| `constraint-driven-development` | Not imported: it creates a project-wide `CONSTRAINTS.md` and may install/ratchet quality gates. That is too invasive to become a default workspace capability; use explicit project requirements and existing `AGENTS.md` quality policy instead. |
| `doubt-driven-development` | Not imported: its fresh-context adversarial loop overlaps the independent plan/spec/defect reviewers and could add a second unbounded review loop. Use the existing bounded reviewer lifecycle. |
| `idea-refine` | Not imported: overlaps with `grilling`, `prototype`, and `to-spec`; retain those as the workspace's explicit discovery paths. |

The Addy Osmani source is MIT-licensed; its license text is retained at `docs/licenses/addyosmani-agent-skills-MIT.txt`. New skills are tagged/routed selectively; their presence does not make them globally active.
