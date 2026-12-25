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
| `cross-layer-contract` | CORE | Shared API/RPC/event/file/persistence/external or independently consumed module contract; not ordinary private calls. |
| `diagnosing-bugs` | CORE | Hard bug, regression, crash, or unexplained performance loss |
| `domain-modeling` | CONDITIONAL | Domain language, glossary, bounded contexts, or ambiguous business concepts |
| `grilling` | CONDITIONAL | User asks to challenge/interrogate a plan, decision, or idea before implementation |
| `improve-codebase-architecture` | MANUAL | User explicitly asks for an architecture-health scan/report and chooses an improvement |
| `tdd` | CONDITIONAL | User requests test-first, red/green/refactor, or a task has a clear test-first seam |
| `triage` | MANUAL | User explicitly asks to triage an issue or external PR into an agent-ready brief |

Frontend/UI routes: `prompts/frontend-vercel-skills.md` owns stack-specific triggers for `vercel-react-best-practices`, `vercel-composition-patterns`, `vercel-react-view-transitions`, and `vercel-react-native-skills`; use `ui-design-to-code` for a supplied design, `ui-design-validator` for design compliance, `ui-interaction-contract` for interaction behavior, `ui-ux-pro-max` for new visual direction, and `web-design-guidelines` for explicit web UI/UX audits.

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
| `prototype` | CONDITIONAL | Throwaway UI/state prototype for a concrete design question |
| `research` | CONDITIONAL | Technical/API/product research using primary sources and citations |
| `to-spec` | MANUAL | User explicitly asks to turn an agreed discussion into a project spec |
| `to-tickets` | MANUAL | Split an approved spec/plan into vertical tickets |
| `implement` | GUARDED | Explicitly invoked implementation entry; follow approved-plan and explicit Git authorization gates |
| `implement-spec` | GUARDED | Explicitly invoked only; follow approved scope and AGENTS.md Git/branch/PR authorization |
| `grill-me` | DELEGATOR | User explicitly invokes the short interview wrapper; delegates to `grilling` |
| `grill-with-docs` | DELEGATOR | User explicitly invokes the interview + documentation wrapper; delegates to `grilling` and `domain-modeling` |
| `wayfinder` | MANUAL | Large multi-session decision/ticket map |
| `to-questionnaire` | MANUAL | User asks for a questionnaire to collect unresolved decisions |
| `wizard` | MANUAL | Human-operated setup, credential, infrastructure, or cutover guide |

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
| `setup-matt-pocock-skills` | MANUAL | Explicit setup of that skill collection |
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
| `chief-of-staff` | NON-CORE | Explicit long-running multi-agent coordination |
| `loop-me` | NON-CORE | Explicit workflow-design interview |
| `teach` | NON-CORE | Structured teaching/learning workflow |
| `wait-what` | NON-CORE | User explicitly says the previous explanation did not land and requests a re-pitch |
| `writing-beats` | NON-CORE | User invokes long-form writing beat exploration |
| `writing-for-agents` | CONDITIONAL | Create/edit agent instructions, prompts, skills, or CLAUDE.md |
| `writing-fragments` | NON-CORE | Unstructured writing-fragment exploration |
| `writing-guidelines` | CONDITIONAL | User explicitly asks for a writing/documentation style audit |
| `writing-shape` | NON-CORE | Paragraph/article shaping workflow |

## Additional engineering skills (Addy Osmani)

| Skill | Status | Trigger |
|---|---|---|
| `accessibility-engineering` | CONDITIONAL | Explicit WCAG/accessibility audit of an existing UI |
| `browser-testing-with-devtools` | CONDITIONAL | Browser DOM/console/network/screenshot/E2E evidence via configured MCP |
| `ci-cd-and-automation` | GUARDED | User requests CI, workflow, or pipeline changes |
| `code-simplification` | CONDITIONAL | Requested behavior-preserving simplification/refactor |
| `deprecation-and-migration` | CONDITIONAL | In-scope API/schema/system migration or deprecation |
| `documentation-and-adrs` | CONDITIONAL | Docs, public API docs, ADRs, changelogs, or drift audit |
| `observability-and-instrumentation` | CONDITIONAL | Requested logging, metrics, tracing, or alerting |
| `performance-optimization` | CONDITIONAL | Measured frontend/backend/query/database bottleneck |
| `shipping-and-launch` | MANUAL | Explicit production-readiness/rollout/rollback planning |
| `source-driven-development` | CONDITIONAL | Version-sensitive API/framework behavior needing official docs |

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
