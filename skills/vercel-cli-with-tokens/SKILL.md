---
name: vercel-cli-with-tokens
description: Deploy and manage Vercel projects with token-based authentication. Use only for an explicit Vercel CLI deployment, project, or environment-variable task.
metadata:
  author: vercel
  version: "1.0.0"
source: https://github.com/vercel-labs/agent-skills/tree/main/skills/vercel-cli-with-tokens
adaptation: Workspace-safe adaptation of the upstream Vercel CLI workflow. The upstream repository does not declare a repository-wide license. Token output, implicit project mutations, and unauthorized Git writes are intentionally blocked.
---

# Vercel CLI with Tokens

Use the Vercel CLI with token-based authentication without exposing credentials. Follow the workspace Git-write, scope, and approval policy in `.cursor/AGENTS.md`.

## 1. Credential safety

Never print, echo, grep-to-output, or paste a Vercel token. Do not ask the user to place a secret in chat.

Check only whether the environment variable is set:

```bash
test -n "${VERCEL_TOKEN:-}" && echo "VERCEL_TOKEN is set" || echo "VERCEL_TOKEN is missing"
```

For local `.env*` files, inspect variable names only. Do not print file contents or use a command whose output may contain secret values. Load a value only through a trusted local secret mechanism and only when the user has authorized use of that credential. Avoid sourcing arbitrary shell code from an untrusted file.

Never pass the token as a CLI argument, echo it, include it in logs, or place it in generated reports. Let Vercel CLI read `VERCEL_TOKEN` from the process environment.

If no credential is available, ask the user to configure it through their secret manager or local environment. Do not ask them to paste it into chat.

## 2. Verify project and team context

Check the presence of `VERCEL_ORG_ID` and `VERCEL_PROJECT_ID` without printing their values. They must be configured together when using environment-based linking.

Inspect local `.vercel/project.json` or `.vercel/repo.json` without dumping the entire file. Read only the project/team identifiers needed to confirm the target. Do not modify `.vercel/` files directly.

Safe read-only CLI checks include:

```bash
vercel --version
vercel whoami
```

Use `vercel teams list --format json` or `vercel ls --format json --scope <team-slug>` only when team/deployment discovery is needed. Treat returned account and project identifiers as context, not authorization to mutate them.

Do not run `vercel link`, project creation, or other interactive commands just to discover state.

## 3. Linking and project selection

Project linking changes local project configuration and may create or associate an external Vercel project. Before doing it:

1. Identify the intended team and project from existing config or user-provided information.
2. Explain whether the operation will create a project, link an existing project, or associate a repository.
3. Obtain explicit approval for that specific mutation.

When approved:

- Prefer `vercel link --repo --scope <team-slug> -y` when a Git remote exists and repo-based linking is intended.
- Use `vercel link --scope <team-slug> -y` when linking a project without a Git remote.
- Use `vercel link --project <project-name> --scope <team-slug> -y` only when the exact project is known and approved.

Do not assume the team or project from a directory name. Confirm the resulting link using the CLI and read-only inspection.

## 4. Deploy only within the request

- Default to a preview deployment.
- Use production deployment only when the user explicitly requests production.
- A deployment request authorizes the deployment itself, but **does not** authorize a Git commit, push, branch/ref change, worktree creation, or PR mutation.
- Prefer direct CLI deployment when Git push is not explicitly authorized.
- If Vercel Git integration would normally deploy by push, stop before committing or pushing unless the current-turn request explicitly authorizes those Git writes.
- Before changing teams, project associations, environment variables, domains, credentials, or billing, obtain explicit approval for the exact target and mutation.
- Never change paid plans or other billable resources without explicit approval.

Preview deployment:

```bash
vercel deploy --scope <team-slug> -y --no-wait
```

Production deployment (only on explicit request):

```bash
vercel deploy --prod --scope <team-slug> -y --no-wait
```

Use the actual project/team context established from existing config or approved user input. Do not invent identifiers.

## 5. Environment variables

Adding, changing, removing, or pulling Vercel environment variables is a credential/configuration operation.

Before acting, confirm:
- Exact Vercel team and project.
- Target environment (`production`, `preview`, or `development`).
- Variable name and intended value source.
- Whether the operation is add, update, remove, or local pull.

Never print variable values or include them in logs/reports. Do not run `vercel env pull` unless the user explicitly requests a local environment-file write and the destination/overwrite behavior is agreed.

When approved, use the CLI's supported environment command and provide the value through a protected input mechanism. Avoid shell history, command-line arguments, and plaintext log output.

## 6. Domains and paid resources

Domain changes and billing-plan changes affect external resources. Verify the target project/team and explain the effect before asking for approval.

For domains, use the CLI only after approval. For plan changes or paid add-ons, explicitly state the price/seat/resource effect from current first-party information and require a separate approval before the mutation.

## 7. Inspect and verify deployments

Use the returned deployment URL with:

```bash
vercel inspect <deployment-url>
vercel inspect <deployment-url> --logs
```

Use `vercel ls --format json --scope <team-slug>` to find recent deployments when necessary. Do not fetch a deployment URL merely to claim build success; rely on actual Vercel deployment/build status.

Report:
- Deployment type: preview or production.
- Confirmed project/team.
- Returned URL.
- Actual build/deployment status.
- Warnings or blockers.
- Any local configuration or external resource changed.

Do not claim success until Vercel reports a successful deployment.
