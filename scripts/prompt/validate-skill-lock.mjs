#!/usr/bin/env node
/**
 * Validate pinned upstream skill metadata and complete local skill coverage.
 *
 * This check is intentionally separate from the PowerShell prompt validator:
 * upstream provenance is JSON data, while workspace prompt rules remain in PowerShell.
 */

import {
  existsSync,
  readFileSync,
  readdirSync,
  realpathSync,
  statSync,
} from "node:fs";
import {
  basename,
  dirname,
  isAbsolute,
  relative,
  resolve,
  sep,
} from "node:path";
import { fileURLToPath } from "node:url";

const scriptDir = dirname(fileURLToPath(import.meta.url));
const root = resolve(scriptDir, "../..");
const manifestPath = resolve(root, "docs/skill-upstream-lock.json");
const skillsRoot = resolve(root, "skills");
const errors = [];

function fail(message) {
  errors.push(message);
}

function isInside(base, candidate) {
  const rel = relative(base, candidate);
  return rel === "" || (
    rel !== ".." &&
    !rel.startsWith(".." + sep) &&
    !isAbsolute(rel)
  );
}

function isValidDate(value) {
  if (typeof value !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(value)) {
    return false;
  }
  const parsed = new Date(value + "T00:00:00.000Z");
  return Number.isFinite(parsed.getTime()) &&
    parsed.toISOString().slice(0, 10) === value;
}

function asArray(value, label) {
  if (!Array.isArray(value)) {
    fail(label + " must be an array");
    return [];
  }
  return value;
}

function resolveSafeRelative(base, value, label) {
  if (typeof value !== "string" || value.trim() === "") {
    fail(label + " must be a non-empty relative path");
    return null;
  }
  if (
    isAbsolute(value) ||
    /^[A-Za-z]:[\\/]/.test(value) ||
    value.startsWith("\\\\")
  ) {
    fail(label + " must be relative: " + value);
    return null;
  }

  const segments = value.split(/[\\/]+/);
  if (segments.some(segment => segment === "." || segment === "..")) {
    fail(label + " must not contain dot-segments: " + value);
    return null;
  }

  const candidate = resolve(base, value);
  if (!isInside(base, candidate)) {
    fail(label + " escapes its allowed root: " + value);
    return null;
  }
  return candidate;
}

function realPathInside(candidate, realBase, label) {
  try {
    const realCandidate = realpathSync(candidate);
    if (!isInside(realBase, realCandidate)) {
      fail(label + " resolves outside its allowed directory");
      return null;
    }
    return realCandidate;
  } catch {
    fail("Missing " + label);
    return null;
  }
}

function validateSource(source, sourceIds, sourceRepositories) {
  if (!source || typeof source !== "object" || Array.isArray(source)) {
    fail("Every source must be an object");
    return;
  }

  const { id, repository, url, commit, license, ref } = source;
  if (
    typeof id !== "string" ||
    !/^[a-z0-9][a-z0-9-]*$/.test(id) ||
    typeof repository !== "string" ||
    !/^[A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+$/.test(repository) ||
    typeof url !== "string" ||
    typeof license !== "string" ||
    license.trim() === "" ||
    typeof ref !== "string" ||
    ref.trim() === ""
  ) {
    fail("Every source must declare valid id, repository, url, ref, and license fields");
    return;
  }

  if (!/^[a-f0-9]{40}$/.test(commit ?? "")) {
    fail("Invalid pinned commit for source " + id);
  }
  if (sourceIds.has(id)) {
    fail("Duplicate upstream source id: " + id);
  }
  if (sourceRepositories.has(repository)) {
    fail("Duplicate upstream repository: " + repository);
  }
  sourceIds.add(id);
  sourceRepositories.add(repository);

  try {
    const parsedUrl = new URL(url);
    if (
      parsedUrl.protocol !== "https:" ||
      parsedUrl.hostname !== "github.com" ||
      parsedUrl.pathname.replace(/\/$/, "") !== "/" + repository ||
      parsedUrl.search !== "" ||
      parsedUrl.hash !== ""
    ) {
      fail("Source URL must point to its declared GitHub repository: " + id);
    }
  } catch {
    fail("Invalid source URL for " + id);
  }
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

  if (
    manifest === null ||
    typeof manifest !== "object" ||
    Array.isArray(manifest)
  ) {
    fail("Skill lock root must be a JSON object");
  } else {
    if (manifest.schemaVersion !== 1) {
      fail("Skill lock must declare schemaVersion: 1");
    }
    if (!isValidDate(manifest.checkedAt)) {
      fail("Skill lock checkedAt must be a real calendar date in YYYY-MM-DD format");
    }

    const sources = asArray(manifest.sources, "sources");
    const skills = asArray(manifest.skills, "skills");
    const localOnlySkills = asArray(manifest.localOnlySkills, "localOnlySkills");

    const sourceIds = new Set();
    const sourceRepositories = new Set();
    for (const source of sources) {
      validateSource(source, sourceIds, sourceRepositories);
    }

    const tracked = new Map();
    const localPaths = new Set();
    let realSkillsRoot = null;
    try {
      realSkillsRoot = realpathSync(skillsRoot);
    } catch {
      fail("Missing skills directory");
    }

    for (const skill of skills) {
      if (!skill || typeof skill !== "object" || Array.isArray(skill)) {
        fail("Every upstream skill entry must be an object");
        continue;
      }

      const { name, source, path: upstreamPath, status } = skill;
      if (
        typeof name !== "string" ||
        !/^[A-Za-z0-9][A-Za-z0-9_-]*$/.test(name) ||
        typeof source !== "string" ||
        typeof upstreamPath !== "string"
      ) {
        fail("Every upstream skill entry must declare a valid name, source, and path");
        continue;
      }
      if (!sourceIds.has(source)) {
        fail("Unknown source id for skill " + name + ": " + source);
      }
      if (!["synced", "verified-current", "workspace-adapted", "partially-synced"].includes(status)) {
        fail("Invalid sync status for skill " + name + ": " + status);
      }

      if (tracked.has(name)) {
        fail("Duplicate skill entry: " + name);
        continue;
      }
      tracked.set(name, "upstream");
      resolveSafeRelative(root, upstreamPath, "Upstream path for " + name);

      const localPath = skill.localPath ?? ("skills/" + name + "/SKILL.md");
      const localFile = resolveSafeRelative(root, localPath, "Skill localPath for " + name);
      if (!localFile) continue;

      const expectedSkillDir = resolve(skillsRoot, name);
      if (
        !isInside(skillsRoot, localFile) ||
        dirname(localFile) !== expectedSkillDir ||
        basename(localFile) !== "SKILL.md"
      ) {
        fail("Skill localPath must be skills/<name>/SKILL.md: " + name + " -> " + localPath);
        continue;
      }

      const normalizedLocalPath = relative(root, localFile).split(sep).join("/");
      if (localPaths.has(normalizedLocalPath)) {
        fail("Duplicate local skill path: " + normalizedLocalPath);
      }
      localPaths.add(normalizedLocalPath);

      let realSkillDir = null;
      if (realSkillsRoot) {
        realSkillDir = realPathInside(
          expectedSkillDir,
          realSkillsRoot,
          "skill directory for " + name,
        );
      }

      if (realSkillDir) {
        const realSkillFile = realPathInside(
          localFile,
          realSkillDir,
          "SKILL.md for " + name,
        );
        if (realSkillFile && !statSync(realSkillFile).isFile()) {
          fail("Skill entry is not a regular file: " + name);
        }

        const dependencies = skill.dependencies === undefined
          ? []
          : asArray(skill.dependencies, "Dependencies for " + name);
        const seenDependencies = new Set();
        for (const dependency of dependencies) {
          if (typeof dependency !== "string" || dependency.trim() === "") {
            fail("Skill dependencies must be non-empty relative paths: " + name);
            continue;
          }
          if (seenDependencies.has(dependency)) {
            fail("Duplicate skill dependency: " + name + " -> " + dependency);
            continue;
          }
          seenDependencies.add(dependency);

          const dependencyPath = resolveSafeRelative(
            expectedSkillDir,
            dependency,
            "Dependency for " + name,
          );
          if (!dependencyPath) continue;
          const realDependency = realPathInside(
            dependencyPath,
            realSkillDir,
            "skill dependency " + name + " -> " + dependency,
          );
          if (realDependency && !statSync(realDependency).isFile()) {
            fail("Skill dependency must resolve to a file: " + name + " -> " + dependency);
          }
        }
      }
    }

    const seenLocalOnly = new Set();
    for (const name of localOnlySkills) {
      if (
        typeof name !== "string" ||
        !/^[A-Za-z0-9][A-Za-z0-9_-]*$/.test(name)
      ) {
        fail("Local-only skill names must be simple directory names");
        continue;
      }
      if (seenLocalOnly.has(name)) {
        fail("Duplicate local-only skill: " + name);
        continue;
      }
      seenLocalOnly.add(name);
      if (tracked.has(name)) {
        fail("Skill is both upstream-tracked and local-only: " + name);
        continue;
      }

      const localDir = resolve(skillsRoot, name);
      const localFile = resolve(localDir, "SKILL.md");
      if (realSkillsRoot) {
        const realDir = realPathInside(
          localDir,
          realSkillsRoot,
          "local-only skill directory " + name,
        );
        if (realDir) {
          const realFile = realPathInside(
            localFile,
            realDir,
            "local-only SKILL.md for " + name,
          );
          if (realFile && !statSync(realFile).isFile()) {
            fail("Local-only skill entry is not a regular file: " + name);
          }
        }
      }
      tracked.set(name, "local");
    }

    let installedNames = [];
    try {
      installedNames = readdirSync(skillsRoot, { withFileTypes: true })
        .flatMap(entry => {
          if (entry.isSymbolicLink()) {
            fail("Installed skill directories must not be symlinks: " + entry.name);
            return [];
          }
          if (!entry.isDirectory()) return [];
          return existsSync(resolve(skillsRoot, entry.name, "SKILL.md"))
            ? [entry.name]
            : [];
        });
    } catch (error) {
      fail("Unable to enumerate installed skills: " + error.message);
    }

    for (const name of installedNames) {
      if (!tracked.has(name)) {
        fail("Installed skill is missing from the upstream lock: " + name);
      }
    }
    for (const name of tracked.keys()) {
      if (!installedNames.includes(name)) {
        fail("Upstream lock references an uninstalled skill: " + name);
      }
    }

    if (tracked.size !== installedNames.length && errors.length === 0) {
      fail("Skill coverage mismatch: lock=" + tracked.size + ", installed=" + installedNames.length);
    }
    if (errors.length === 0) {
      console.log(
        "Skill upstream lock: PASS (" +
        skills.length + " upstream-tracked + " +
        localOnlySkills.length + " local-only = " +
        installedNames.length + " installed)",
      );
    }
  }
}

if (errors.length > 0) {
  console.error("Skill upstream lock: FAIL");
  for (const error of errors) console.error("- " + error);
  process.exitCode = 1;
}
