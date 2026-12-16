# `.cursor` — AI Agent Workspace

> **Language / Ngôn ngữ:** [English](README.md) · [Tiếng Việt](README.vi.md)

A reusable operating system for AI coding agents.

The design principle is:

```text
Read only what is needed
→ identify what must stay true
→ make the smallest safe change
→ verify at the right depth
→ report evidence and residual risk
```

This repository is intentionally general-purpose. Application-specific rules belong in the target application's repository.

## Start here

| Purpose | Canonical owner |
|---|---|
| Global risk, routing, approval, context, verification | [`AGENTS.md`](AGENTS.md) |
| Frontend | [`prompts/frontend.md`](prompts/frontend.md) |
| Java / Spring / GraphQL backend | [`prompts/backend.md`](prompts/backend.md) |
| Node / Express / Prisma backend | [`prompts/backend-node.md`](prompts/backend-node.md) |
| Shared security baseline | [`prompts/security-baseline.md`](prompts/security-baseline.md) |
| Project initialization | [`prompts/project-init.md`](prompts/project-init.md) |
| FE initialization | [`prompts/project-init-fe.md`](prompts/project-init-fe.md) |
| BE initialization | [`prompts/project-init-be.md`](prompts/project-init-be.md) |
| Split FE/BE initialization | [`prompts/project-init-split.md`](prompts/project-init-split.md) |
| FE↔BE contract | [`prompts/project-init-contract.md`](prompts/project-init-contract.md) |
| Pre-coding evidence and failure analysis | [`prompts/reference-crosscheck.md`](prompts/reference-crosscheck.md) |
| Universal requirement traceability | [`prompts/requirement-traceability.md`](prompts/requirement-traceability.md) |
| Pre-approval plan coverage review | [`agents/plan-completeness-reviewer.md`](agents/plan-completeness-reviewer.md) |
| Cross-repository / phased dependency work | [`prompts/cross-repo-changes.md`](prompts/cross-repo-changes.md) |
| Staged / branch / working-tree review | [`prompts/staged-review.md`](prompts/staged-review.md) |
| Prompt, rule, and workflow audit | [`prompts/prompt-engineer.md`](prompts/prompt-engineer.md) |
| Approved-plan execution lifecycle | [`prompts/autonomous-execution.md`](prompts/autonomous-execution.md) |
| UI design planning from screenshot/Figma | [`prompts/ui-design-plan.md`](prompts/ui-design-plan.md) |
| UI design implementation | [`prompts/ui-design-to-code.md`](prompts/ui-design-to-code.md) |
| Review baseline | [`prompts/review-output-baseline.md`](prompts/review-output-baseline.md) |
| Cross-stack state, command, effect, and async lifecycle correctness | [`prompts/state-control-flow.md`](prompts/state-control-flow.md) |
| Testing | [`prompts/testing.md`](prompts/testing.md) |
| Context-heavy and multi-phase work | [`prompts/context-management.md`](prompts/context-management.md) |
| Refactoring | [`prompts/refactor.md`](prompts/refactor.md) |
| Skill router | [`prompts/skill-routing.md`](prompts/skill-routing.md) |
| Frontend skill router | [`prompts/frontend-vercel-skills.md`](prompts/frontend-vercel-skills.md) |
| Skill inventory | [`docs/skill-inventory.md`](docs/skill-inventory.md) |
| Pinned upstream skill versions | [`docs/skill-upstream-lock.json`](docs/skill-upstream-lock.json) |
| Security provenance | [`docs/security-skill-provenance.md`](docs/security-skill-provenance.md) |
| Workspace validator | [`scripts/prompt/validate-workspace.ps1`](scripts/prompt/validate-workspace.ps1) |

## Architecture

```text
AGENTS.md
   ↓
primary domain prompt
   ↓
canonical policy / contract
   ↓
conditional specialized skill
   ↓
validator / tests / runtime evidence
```

One rule has one owner. Other files reference the owner instead of copying the policy. `AGENTS.md` stays the lightweight kernel for scope, risk, approval, routing, and safety; context budgeting is delegated to `context-management.md` when its trigger applies.

## Approved-plan execution

For Standard/High work, and any task where a plan is explicitly requested, the approved plan is the execution contract:

user request + issue/spec/design/contracts + relevant linked decisions
→ source inventory with revisions
→ atomic requirement ledger and explicit dispositions
→ bidirectional requirement ↔ TODO ↔ verification audit
→ independent read-only plan-completeness review
→ user approves the plan once
→ implementation
→ spec-and-scope review + independent defect-and-regression review
→ fix only evidence-backed in-scope findings
→ automated tests + Chrome DevTools MCP E2E for frontend runtime changes
→ final diff/scope audit
→ COMPLETED only when all required checks pass

The correction loop is bounded to **3 review/fix/test cycles** per approved plan. It stops earlier when the same failure remains without new evidence or progress. Remaining issues or unavailable required environments are reported as NEEDS_DECISION / BLOCKED, never as completed. Out-of-scope observations stay in a separate follow-up register.

Before creating a plan, the agent searches the target workspace for an existing plan matching the task ID and scope. A matching plan is reused; it is never duplicated just to refresh its format. For an approved/in-progress plan, the agent resumes the first unchecked task TODO and preserves all completed work. Approval and BLOCKED gates remain in force. If the existing plan lacks the standard execution ledger, the agent adds it to the same file without replacing its task TODOs.

Every plan also carries a visible T01–T12 execution checklist, a three-cycle log, and verification evidence. The agent ticks each item immediately after completion through `scripts/plan-state.mjs`. After approval, the plan is registered in local runtime state and the Cursor Stop Hook follows up while required TODOs remain. The hook runs only for an active plan and has a separate ceiling of five automatic follow-up turns; exhaustion marks the plan BLOCKED. A blocked plan can be resumed with `resume --reason`, preserving its TODOs and cycle history. A separate read-only plan-completeness-reviewer checks every requested plan before presentation. After implementation, two isolated, read-only reviewer subagents handle spec/scope and defect/regression passes.

### Ownership model

- `AGENTS.md` — global risk, scope, approval, routing, context, Git/data safety, verification.
- `prompts/` — task and stack orchestration, including conditional context-management guidance.
- `agents/plan-completeness-reviewer.md` — independent pre-approval audit of source coverage, requirement dispositions, TODO traceability, and scope classification.
- `security-baseline.md` — shared security policy and invariants.
- `contracts/` — machine-readable expected behavior.
- `skills/` — reusable specialized capabilities; upstream content is treated as external dependency, and curated security skills preserve provenance.
- `scripts/` — executable validation.
- `docs/` — inventory, provenance, examples, maintenance notes.

## Security workflow

Security is progressive-disclosure, not a giant default checklist:

```text
Security-sensitive task
        ↓
security-baseline.md
        ↓
specialized skill when triggered
        ↓
security verification
```

The baseline covers authentication, authorization, resource/tenant isolation, input/application security, browser security, secrets, service boundaries, observability, and dependency risk.

Curated specialized skills include:

- Trail of Bits sharp-edges
- Trail of Bits variant-analysis
- DevSecOps security scanning
- Malicious npm package triage
- OPA/Gatekeeper policy-as-code

They are conditional and must not be loaded merely because they exist.

## FE / BE initialization

`project-init-fe.md` and `project-init-be.md` are deliberately thin orchestration layers. They resolve only stack-specific setup and delegate shared security and contract policy to their canonical owners.

For split applications:

```text
project-init-split
   ├── project-init-fe
   ├── project-init-be
   └── project-init-contract (only when concrete API semantics are in scope)
```

The split orchestrator is one workflow family, so the normal prompt cap does not incorrectly reject its declared children.

## Contracts and validators

The repository includes contracts for:

- UI design
- FE↔BE boundaries
- backend state transitions

Schemas use explicit core fields and a deliberate `metadata` extension point rather than accepting arbitrary unknown properties everywhere.

Run the workspace validator locally:

```powershell
powershell -ExecutionPolicy Bypass -File .cursor/scripts/prompt/validate-workspace.ps1
```

CI runs the same workspace validator and parses every JSON contract on every push and pull request.

## MCP configuration

This repository does **not** contain workspace-specific database credentials or internal MCP configuration.

Use [`mcp.example.json`](mcp.example.json) as the portable baseline and provide local/private MCP configuration through the user's actual Cursor environment.

Never commit production database URIs, internal project paths, or read/write credentials into this general-purpose repository.

## Operational scripts

The optional Windows Cursor cleanup script is non-destructive by default:

```powershell
# Preview only (default)
.\cleanup-cursor.ps1

# Preview cache deletion actions
.\cleanup-cursor.ps1 -Apply -WhatIf

# Remove cache directories only
.\cleanup-cursor.ps1 -Apply

# Also clean Agent/chat history after a verified database backup
.\cleanup-cursor.ps1 -Apply -CleanAgentHistory -Confirm

# Remove the legacy state.vscdb.backup only when explicitly requested
.\cleanup-cursor.ps1 -Apply -RemoveLegacyDatabaseBackup -Confirm
```

The script never force-closes Cursor. Close Cursor manually before applying cleanup. Agent/chat history and the legacy database backup are retained unless their explicit switches are supplied. The script supports -WhatIf and -Confirm; failed SQLite operations or backup verification stop the run and do not report success.

## Skill inventory

See [`docs/skill-inventory.md`](docs/skill-inventory.md) for skill status and [`docs/skill-upstream-lock.json`](docs/skill-upstream-lock.json) for pinned upstream commits, source paths, and per-skill sync state. Upstream skills are updated from pinned source commits; workspace adaptations retain local safety rules.

Do not treat an unreferenced skill as broken simply because it is not part of the default workflow.

## Maintenance

After changing prompts, rules, contracts, routing, or skill provenance:

```text
1. Check canonical ownership
2. Check prompt/skill references
3. Check contract schemas
4. Run validate-workspace.ps1
5. Let CI enforce the same checks
```

When a new bug exposes a reusable failure pattern, update the canonical rule owner or verification method. Do not build a permanent catalog of one-off bug examples into general prompts.

## Language versions

- English: [`README.md`](README.md)
- Vietnamese: [`README.vi.md`](README.vi.md)

Keep both descriptions semantically aligned when the architecture changes.
