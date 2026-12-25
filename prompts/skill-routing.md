# SKILL ROUTING

## Purpose and ownership

This prompt owns the complete skill-selection matrix for this workspace. It is a router, not a replacement for the selected skill's `SKILL.md`.

Load it when:
- a task has a clear signal for specialized engineering, security, product, writing, or platform capability;
- the primary prompt says to select a skill;
- the task spans domains and the appropriate skill is not obvious.

Do not load it for unrelated Trivial/Quick edits when the domain prompt already gives an exact skill route. Do not load every selected skill speculatively.

`AGENTS.md` owns global risk, scope, approval, safety, and Git-write policy. Domain prompts own stack workflows. `frontend-vercel-skills.md` remains the detailed frontend skill router. `docs/skill-inventory.md` documents status and provenance.

## Status model

| Status | Meaning | Invocation |
|---|---|---|
| `CORE` | Directly supports recurring software engineering work | Load only when task signal matches |
| `CONDITIONAL` | Useful for a specific concern or domain | Load only when the stated trigger is present |
| `MANUAL` | User-invoked workflow or operational action | Do not invoke unless the user asks for that workflow |
| `DELEGATOR` | Deliberately thin wrapper that delegates to another skill | Keep thin; do not duplicate the destination skill |
| `TOOL-SPECIFIC` | Depends on a particular agent/runtime | Use only in that runtime |
| `NON-CORE` | Educational, writing, persona, or other specialized utility | Do not route during normal coding by default |
| `GUARDED` | Contains side effects or instructions that need explicit authorization / local override | Never auto-route; apply AGENTS.md before any side effect |

A short skill is not automatically incomplete. A `DELEGATOR` can be intentionally brief. A skill with only frontmatter, missing procedure, or incompatible mandatory steps is incomplete and must be repaired or explicitly marked unsupported—not silently treated as a usable workflow.

## Core engineering

| Skill | Status | Trigger / responsibility |
|---|---|---|
| `backend-contract-validation` | CORE | Backend behavior, persistence, transactions, side effects, concurrency, idempotency, public API contracts |
| `backend-state-transition` | CORE | Workflow/status/approval lifecycle and mutation transition rules |
| `code-review` | CORE | User requests branch, PR, commit-range, or WIP code review; review a fixed diff against spec and standards |
| `codebase-design` | CONDITIONAL | Design/deepen a module interface, boundary, seam, or testability model |
| `cross-layer-contract` | CORE | A meaningful contract boundary between components/systems: API, RPC, GraphQL, event/message, file/CLI, persistence adapter, external integration, or independently consumed module interface. Do not route for ordinary private calls. |
| `diagnosing-bugs` | CORE | Hard-to-reproduce defect, regression, crash, or performance degradation |
| `domain-modeling` | CONDITIONAL | Domain vocabulary, glossary, bounded contexts, ADR, or ambiguous business concepts |
| `grilling` | CONDITIONAL | User asks to challenge/interrogate a plan, decision, or idea before implementation |
| `improve-codebase-architecture` | MANUAL | User explicitly asks for an architecture-health scan/report and chooses an improvement |
| `tdd` | CONDITIONAL | User requests test-first, red/green/refactor, or a task has a clear test-first seam |
| `triage` | MANUAL | User explicitly asks to triage an issue or external PR into an agent-ready brief |

Frontend selection is owned by `prompts/frontend-vercel-skills.md`. Its skill families are:

| Skill | Trigger |
|---|---|
| `ui-design-to-code` | Implement/review against an existing screenshot, Figma, or mockup |
| `ui-design-validator` | Prove an implementation against a UI design contract |
| `ui-interaction-contract` | Define/verify forms, navigation, mutation, loading, success, failure, or async interaction |
| `ui-ux-pro-max` | UX/design decision only when no authoritative existing design or repository peer resolves it |
| `vercel-composition-patterns` | Shared React component API, compound components, render props, providers, boolean-prop proliferation |
| `vercel-react-best-practices` | React/Next.js architecture, data fetching, rendering, bundle, or performance |
| `vercel-react-native-skills` | React Native / Expo / native platform work |
| `vercel-react-view-transitions` | React View Transition API, route/shared-element or enter/exit motion |
| `web-design-guidelines` | Explicit web UI, responsive, accessibility, or UX audit |

Do not use generic UI/UX guidance to redesign an authoritative Figma/screenshot or an established peer screen.

## Security

These skills are curated security capabilities. Load them only when the concern is within their trigger; they do not replace `security-baseline.md`.

| Skill | Trigger |
|---|---|
| `trailofbits-sharp-edges` | Security-sensitive API/config/auth design, dangerous defaults, footguns, or fail-open behavior |
| `trailofbits-variant-analysis` | After a concrete defect/vulnerability is confirmed and equivalent root-cause variants should be searched |
| `anthropic-devsecops-security-scanning` | CI/CD security gates, SAST/SCA/secrets/container/IaC/DAST |
| `anthropic-malicious-npm-package-triage` | Vet an npm dependency or investigate a suspected malicious package |
| `anthropic-opa-policy-as-code` | Implement/test OPA or Gatekeeper policy enforcement |

## Planning, discovery, and product workflows

| Skill | Status | Trigger / guard |
|---|---|---|
| `prototype` | CONDITIONAL | Throwaway UI/state/logic prototype to answer a concrete design question; not production implementation |
| `research` | CONDITIONAL | User asks for technical/API/product research against primary sources; use foreground tools and cite findings |
| `to-spec` | MANUAL | User explicitly asks to turn an agreed discussion into a project spec |
| `to-tickets` | MANUAL | User explicitly asks to split an approved spec/plan into vertical tracer tickets |
| `implement` | GUARDED | Explicitly invoked implementation entry; follow approved-plan and explicit Git authorization gates |
| `implement-spec` | GUARDED | Explicitly invoked only; follow approved scope and AGENTS.md Git/branch/PR authorization |
| `grill-me` | DELEGATOR | User explicitly invokes the short interview wrapper; delegates to `grilling` |
| `grill-with-docs` | DELEGATOR | User explicitly invokes the interview + documentation wrapper; delegates to `grilling` and `domain-modeling` |
| `wayfinder` | MANUAL | Multi-session, large-scale decision/ticket map; user-invoked only |
| `to-questionnaire` | MANUAL | User asks for a questionnaire to collect unresolved decisions |
| `wizard` | MANUAL | User needs a human-operated setup, credential, infrastructure, dashboard, or cutover guide |

## Platform, repository, and operational workflows

| Skill | Status | Trigger / guard |
|---|---|---|
| `deploy-to-vercel` | GUARDED | User explicitly requests a Vercel deployment; deployment side effects must match that request |
| `vercel-cli-with-tokens` | GUARDED | User explicitly requests token-based Vercel CLI/auth/environment setup; never reveal token values |
| `vercel-optimize` | MANUAL | User requests a deployed Vercel cost/performance audit |
| `resolving-merge-conflicts` | GUARDED | User requests help resolving an active merge/rebase conflict; never auto-abort, commit, or continue a rebase |
| `migrate-to-shoehorn` | CONDITIONAL | User requests conversion of TypeScript test assertions to `@total-typescript/shoehorn` |
| `setup-pre-commit` | GUARDED | User explicitly requests Husky/lint-staged/pre-commit setup; no automatic commit |
| `setup-ts-deep-modules` | MANUAL | User explicitly requests deep-module/dependency-cruiser enforcement |
| `setup-matt-pocock-skills` | MANUAL | User explicitly requests setup of that skill collection and its tracker/document conventions |
| `scaffold-exercises` | CONDITIONAL | User asks to scaffold coding-course/exercise directories or files |
| `pr` | MANUAL | User explicitly asks to draft a PR description; creation/update still follows Git authorization |
| `retro` | MANUAL | User explicitly asks for a session/workflow retrospective |

## Tool-specific, communication, and non-core utilities

| Skill | Status | Trigger / guard |
|---|---|---|
| `caveman` | CORE | Communication mode required by AGENTS.md; apply to chat, not persisted artifacts |
| `claude-handoff` | TOOL-SPECIFIC | User asks for handoff to a Claude Code background agent; never claim this works in Cursor |
| `git-guardrails-claude-code` | TOOL-SPECIFIC | User asks to configure Claude Code Git hooks; not a Cursor policy |
| `handoff` | MANUAL | User asks for a portable handoff summary for a fresh session/agent |
| `ask-matt` | NON-CORE | User requests the skill-finder/persona workflow |
| `chief-of-staff` | NON-CORE | User explicitly requests long-running strategic multi-agent coordination |
| `loop-me` | NON-CORE | User explicitly requests a workflow-design interview |
| `teach` | NON-CORE | User asks for a structured teaching/learning workflow |
| `wait-what` | NON-CORE | User explicitly says the previous explanation did not land and requests a re-pitch |
| `writing-beats` | NON-CORE | User invokes long-form writing beat exploration |
| `writing-for-agents` | CONDITIONAL | Create/edit agent instructions, prompts, skills, or CLAUDE.md |
| `writing-fragments` | NON-CORE | User invokes unstructured writing-fragment exploration |
| `writing-guidelines` | CONDITIONAL | User explicitly asks for a writing/documentation style audit |
| `writing-shape` | NON-CORE | User invokes paragraph/article shaping workflow |

## Addy Osmani-derived specialized engineering skills

These skills were compared against the existing workspace workflows and added only where they contribute a distinct capability. Load them on trigger; do not load the whole collection.

| Skill | Status | Trigger / responsibility |
|---|---|---|
| `accessibility-engineering` | CONDITIONAL | Explicit WCAG 2.2 AA audit/remediation of an existing UI; automated checks plus keyboard/screen-reader/manual verification. |
| `browser-testing-with-devtools` | CONDITIONAL | Browser runtime verification/debugging: DOM, console, network, screenshots, accessibility tree, or browser performance. Use an already configured DevTools MCP server only. |
| `ci-cd-and-automation` | GUARDED | User requests CI/CD, quality-gate, workflow, or pipeline changes; pipeline edits must not implicitly deploy, publish, or mutate external infrastructure. |
| `code-simplification` | CONDITIONAL | User asks to simplify/refactor existing working code for clarity; preserve behavior and limit cleanup to the requested scope. |
| `deprecation-and-migration` | CONDITIONAL | Explicit migration/deprecation or an in-scope compatibility/schema transition; destructive steps remain separately gated. |
| `documentation-and-adrs` | CONDITIONAL | Update project documentation, public API docs, changelogs, runbooks, ADRs, or check documentation drift. Use `domain-modeling` for domain vocabulary/bounded contexts. |
| `observability-and-instrumentation` | CONDITIONAL | Add or review structured logs, metrics, traces, alerts, dashboards, or production diagnostics; protect secrets and personal data. |
| `performance-optimization` | CONDITIONAL | Investigate/optimize a measured frontend, backend, query, or database bottleneck. Measure before changing code; `vercel-optimize` remains the deployed Vercel audit workflow. |
| `shipping-and-launch` | MANUAL | User asks for production-readiness, rollout, monitoring, or rollback planning. This skill does not authorize deployment/release/merge. |
| `source-driven-development` | CONDITIONAL | Version-sensitive framework/library/API behavior or explicit official-documentation verification before implementation; use `research` for broader research tasks. |

## Invocation discipline

1. Check the trigger before reading a skill. A name appearing in a task is not sufficient unless the task actually requires that capability.
2. Read the selected `SKILL.md` in full before applying it. Follow its references only when their triggers apply.
3. Never bulk-load the skills directory. Do not read two skills that own the same decision.
4. A domain prompt may already have routed the skill; do not route/load it again.
5. User-invoked workflows remain user-invoked. Do not convert a `MANUAL`, `TOOL-SPECIFIC`, or `NON-CORE` skill into automatic routing.
6. A `GUARDED` skill cannot override AGENTS.md. Explicit authorization is still required for commit, push, branch/ref movement, PR creation/update, deployment, credentials, external tracker mutations, or destructive operations.
7. If a referenced skill is missing, has no operational body, or contradicts the workspace policy, do not pretend it ran. Use a safe local adaptation only when the intent is clear; otherwise report the gap.

## Maintenance

After every skill sync or route change:

- Reconcile this matrix with the installed `skills/*/SKILL.md` tree and `docs/skill-inventory.md`.
- Verify all referenced names exist.
- Keep wrappers intentionally thin; enrich incomplete workflows rather than copying another skill's content.
- Keep runtime-specific skills out of cross-runtime defaults.
- Run `scripts/prompt/validate-workspace.ps1` and the CI tests.
