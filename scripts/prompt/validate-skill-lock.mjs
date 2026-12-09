#!/usr/bin/env node
/**
 * Validate pinned upstream skill metadata and complete local skill coverage.
 *
 * This check is intentionally separate from the PowerShell prompt validator:
 * upstream provenance is JSON data, while workspace prompt rules remain in PowerShell.
 */

import { existsSync, readFileSync, readdirSync } from "node:fs";
import { dirname, isAbsolute, relative, resolve, sep } from "node:path";
import { fileURLToPath } from "node:url";

const scriptDir = dirname(fileURLToPath(import.meta.url));
const root = resolve(scriptDir, "../..");
const manifestPath = resolve(root, "docs/skill-upstream-lock.json");
const skillsRoot = resolve(root, "skills");
const errors = [];

function fail(message) {
  errors.push(message);
}

function isInsideRoot(candidate) {
  const rel = relative(root, candidate);
  return rel !== ".." && !rel.startsWith(".." + sep) && !isAbsolute(rel);
}

if (!existsSync(manifestPath)) {
  fail("Missing docs/skill-upstream-lock.json");
} else {
  let manifest;
  try {
    manifest = JSON.parse(readFileSync(manifestPath, "utf8"));
  } catch (error) {
    fail("Invalid docs/skill-upstream-lock.json: " + error.message);
  }

  if (manifest) {
    if (manifest.schemaVersion !== 1) {
      fail("Skill lock must declare schemaVersion: 1");
    }
    if (!/^\d{4}-\d{2}-\d{2}$/.test(manifest.checkedAt ?? "")) {
      fail("Skill lock checkedAt must use YYYY-MM-DD");
    }

    const sourceIds = new Set();
    for (const source of manifest.sources ?? []) {
      if (!source?.id || !source?.repository || !source?.url) {
        fail("Every source must declare id, repository, and url");
        continue;
      }
      if (!/^[a-f0-9]{40}$/.test(source.commit ?? "")) {
        fail("Invalid pinned commit for source " + source.id);
      }
      if (sourceIds.has(source.id)) {
        fail("Duplicate upstream source id: " + source.id);
      }
      sourceIds.add(source.id);
    }

    const tracked = new Map();
    for (const skill of manifest.skills ?? []) {
      if (!skill?.name || !skill?.source || !skill?.path) {
        fail("Every upstream skill entry must declare name, source, and path");
        continue;
      }
      if (!sourceIds.has(skill.source)) {
        fail("Unknown source id for skill " + skill.name + ": " + skill.source);
      }
      if (!["synced", "verified-current", "workspace-adapted", "partially-synced"].includes(skill.status)) {
        fail("Invalid sync status for skill " + skill.name + ": " + skill.status);
      }
      if (tracked.has(skill.name)) {
        fail("Duplicate skill entry: " + skill.name);
        continue;
      }

      const localPath = skill.localPath ?? ("skills/" + skill.name + "/SKILL.md");
      const localFile = resolve(root, localPath);
      if (!isInsideRoot(localFile)) {
        fail("Skill localPath escapes workspace root: " + skill.name);
      } else if (!existsSync(localFile)) {
        fail("Skill lock points to a missing local file: " + skill.name + " -> " + localPath);
      }

      for (const dependency of skill.dependencies ?? []) {
        const dependencyPath = resolve(dirname(localFile), dependency);
        if (!isInsideRoot(dependencyPath)) {
          fail("Skill dependency escapes workspace root: " + skill.name + " -> " + dependency);
        } else if (!existsSync(dependencyPath)) {
          fail("Missing skill dependency: " + skill.name + " -> " + dependency);
        }
      }
      tracked.set(skill.name, "upstream");
    }

    for (const name of manifest.localOnlySkills ?? []) {
      if (!name) continue;
      if (tracked.has(name)) {
        fail("Skill is both upstream-tracked and local-only: " + name);
        continue;
      }
      const localFile = resolve(skillsRoot, name, "SKILL.md");
      if (!existsSync(localFile)) {
        fail("Local-only skill is missing SKILL.md: " + name);
      }
      tracked.set(name, "local");
    }

    let installedNames = [];
    try {
      installedNames = readdirSync(skillsRoot, { withFileTypes: true })
        .filter((entry) => entry.isDirectory())
        .map((entry) => entry.name)
        .filter((name) => existsSync(resolve(skillsRoot, name, "SKILL.md")));
    } catch (error) {
      fail("Unable to enumerate installed skills: " + error.message);
    }

    for (const name of installedNames) {
      if (!tracked.has(name)) fail("Installed skill is missing from the upstream lock: " + name);
    }
    for (const name of tracked.keys()) {
      if (!installedNames.includes(name)) fail("Upstream lock references an uninstalled skill: " + name);
    }

    if (tracked.size !== installedNames.length && errors.length === 0) {
      fail("Skill coverage mismatch: lock=" + tracked.size + ", installed=" + installedNames.length);
    }
    if (errors.length === 0) {
      console.log("Skill upstream lock: PASS (" + manifest.skills.length + " upstream-tracked + " + manifest.localOnlySkills.length + " local-only = " + installedNames.length + " installed)");
    }
  }
}

if (errors.length > 0) {
  console.error("Skill upstream lock: FAIL");
  for (const error of errors) console.error("- " + error);
  process.exitCode = 1;
}
