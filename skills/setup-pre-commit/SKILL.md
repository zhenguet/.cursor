---
name: setup-pre-commit
description: Set up Husky pre-commit hooks with lint-staged, formatting, type checking, and tests. Use when the user explicitly asks to configure commit-time checks.
---

# Setup Pre-Commit Hooks

## Scope

Configure repository checks that run before a developer's future commits. This workflow does not need to create a commit to prove that the hooks are wired correctly.

## Steps

1. **Inspect the repository.** Detect package manager from lockfiles, inspect existing Husky/lint-staged/Prettier configuration, and preserve existing scripts/hooks.
2. **Plan minimal changes.** Reuse existing tooling. Do not replace a working hook configuration or package manager.
3. **Install only missing dependencies.** Use the detected package manager and the repository's existing package scripts.
4. **Configure Husky.** Use the version-appropriate setup command. Preserve existing hooks and lifecycle scripts.
5. **Configure lint-staged.** Run formatting only on staged files; avoid global globs or commands that rewrite unrelated files.
6. **Add verification commands.** Include typecheck/test only when those scripts exist and are safe/fast enough for a pre-commit hook. Avoid duplicating expensive CI checks unnecessarily.
7. **Verify without committing.** Run the hook command or lint-staged against a controlled temporary/staged fixture when feasible. Inspect the final diff and confirm no unrelated files changed.
8. **Document usage.** Explain how the user's future commits will invoke the hook and how to diagnose a failure.

## Example lint-staged configuration

```json
{
  "*": "prettier --ignore-unknown --write"
}
```

Adapt the configuration to the repository's file types and existing formatter. Do not overwrite an existing `.prettierrc` or equivalent configuration.

## Safety

- Follow `.cursor/AGENTS.md` for approval and scope.
- Do not run `git commit`, `git push`, create a branch, or open a PR. The user asked to configure hooks, not to create a commit.
- Do not stage unrelated files.
- If a verification method requires a real commit, explain the limitation and let the user explicitly request that commit.

## Completion

Report changed config files, dependencies added, commands run, verification result, and any manual step the user still needs to perform.
