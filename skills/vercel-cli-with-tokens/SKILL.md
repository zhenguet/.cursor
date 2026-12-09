---
name: vercel-cli-with-tokens
description: Deploy and manage Vercel projects with token-based authentication. Use only for an explicit Vercel CLI deployment, project, or environment-variable task.
metadata:
  author: vercel
  version: "1.0.0"
---

# Vercel CLI with Tokens

Use the Vercel CLI with token-based authentication without exposing credentials. Follow the workspace Git-write and approval policy in `.cursor/AGENTS.md`.

## 1. Verify authentication without displaying secrets

Never print, echo, grep-to-output, or paste a Vercel token. Do not ask the user to place a secret in chat.

Check only whether the environment variable is set:

```bash
test -n "${VERCEL_TOKEN:-}" && echo "VERCEL_TOKEN is set" || echo "VERCEL_TOKEN is missing"
```

For a local `.env` file, inspect variable names only. Do not print file contents. Load a variable only through a trusted local mechanism and only when the user has authorized use of that credential. Avoid sourcing arbitrary shell code from an untrusted file.

Never pass the token as a CLI argument or include it in logs. Let the Vercel CLI read `VERCEL_TOKEN` from the process environment.

If no credential is available, ask the user to configure it through their secret manager or local environment. Do not request that the value be pasted into chat.

## 2. Verify project and team context

Check the presence of project/team identifiers without printing secret values. Confirm that `VERCEL_ORG_ID` and `VERCEL_PROJECT_ID` are both set when using environment-based linking. Inspect local `.vercel/project.json` or `.vercel/repo.json` without exposing any secret fields.

Do not run linking or project-creation commands just to discover state. Read local config first; use read-only identity/list commands when appropriate.

## 3. Deploy only within the request

- Default to a preview deployment.
- Use production deployment only when the user explicitly requests production.
- A request to deploy authorizes the deployment itself, but not a Git commit, push, branch creation, history rewrite, or PR mutation.
- Prefer CLI deployment when no Git push is explicitly authorized.
- Before adding/changing environment variables, domains, team/project links, or billing plans, explain the exact external mutation and obtain explicit approval.
- Never change paid plans or other billable resources without explicit approval.

## 4. Commands

Preview deployment:

```bash
vercel deploy -y --no-wait
```

Production (only on explicit request):

```bash
vercel deploy --prod --scope <team-slug> -y --no-wait
```

Use the actual project/team context established from local config or approved user input. Do not invent identifiers.

## 5. Environment variables

Adding, changing, or removing a Vercel environment variable is an external configuration mutation. Confirm the target project, environment, variable name, and intended value source with the user before applying it. Never print the value in command output or include it in the final report.

## 6. Verify and report

Inspect the deployment result with the CLI or dashboard. Report the deployment type (preview/production), project/team, returned URL, build status, and any warnings. Do not claim success until the platform reports a successful deployment.
