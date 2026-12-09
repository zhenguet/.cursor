import test from 'node:test';
import assert from 'node:assert/strict';
import {
  mkdtemp,
  mkdir,
  readFile,
  rm,
  symlink,
  unlink,
  writeFile,
} from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';

const SOURCE_VALIDATOR = fileURLToPath(new URL('../prompt/validate-skill-lock.mjs', import.meta.url));

function validManifest() {
  return {
    schemaVersion: 1,
    checkedAt: '2026-12-09',
    sources: [{
      id: 'example-source',
      repository: 'example/skills',
      ref: 'main',
      commit: 'a'.repeat(40),
      license: 'MIT',
      url: 'https://github.com/example/skills',
    }],
    skills: [{
      name: 'example-skill',
      source: 'example-source',
      path: 'skills/example-skill/SKILL.md',
      status: 'synced',
      dependencies: ['references/guide.md'],
    }],
    localOnlySkills: [],
  };
}

async function createWorkspace(t) {
  const root = await mkdtemp(path.join(os.tmpdir(), 'cursor-skill-lock-'));
  const validator = path.join(root, 'scripts', 'prompt', 'validate-skill-lock.mjs');
  const skillDir = path.join(root, 'skills', 'example-skill');
  await mkdir(path.dirname(validator), { recursive: true });
  await mkdir(path.join(skillDir, 'references'), { recursive: true });
  await mkdir(path.join(root, 'docs'), { recursive: true });
  await writeFile(validator, await readFile(SOURCE_VALIDATOR, 'utf8'), 'utf8');
  await writeFile(path.join(skillDir, 'SKILL.md'), '# Example skill\n', 'utf8');
  await writeFile(path.join(skillDir, 'references', 'guide.md'), '# Guide\n', 'utf8');
  await writeFile(
    path.join(root, 'docs', 'skill-upstream-lock.json'),
    JSON.stringify(validManifest(), null, 2),
    'utf8',
  );
  t.after(() => rm(root, { recursive: true, force: true }));
  return { root, validator, skillDir };
}

async function writeManifest(root, manifest) {
  await writeFile(
    path.join(root, 'docs', 'skill-upstream-lock.json'),
    JSON.stringify(manifest, null, 2),
    'utf8',
  );
}

function runValidator(validator, cwd) {
  return spawnSync(process.execPath, [validator], { cwd, encoding: 'utf8' });
}

test('accepts a valid pinned manifest with complete skill coverage', async t => {
  const { root, validator } = await createWorkspace(t);
  const result = runValidator(validator, root);
  assert.equal(result.status, 0, result.stderr);
  assert.match(result.stdout, /1 upstream-tracked \+ 0 local-only = 1 installed/);
});

test('rejects impossible calendar dates instead of accepting a date-shaped string', async t => {
  const { root, validator } = await createWorkspace(t);
  const manifest = validManifest();
  manifest.checkedAt = '2026-02-31';
  await writeManifest(root, manifest);
  const result = runValidator(validator, root);
  assert.notEqual(result.status, 0);
  assert.match(result.stderr, /real calendar date/);
});

test('rejects malformed manifest collection types with a useful error', async t => {
  const { root, validator } = await createWorkspace(t);
  const manifest = validManifest();
  manifest.skills = { unexpected: true };
  await writeManifest(root, manifest);
  const result = runValidator(validator, root);
  assert.notEqual(result.status, 0);
  assert.match(result.stderr, /skills must be an array/);
});

test('rejects upstream and local paths containing traversal segments', async t => {
  const { root, validator } = await createWorkspace(t);
  const manifest = validManifest();
  manifest.skills[0].path = '../outside/SKILL.md';
  manifest.skills[0].localPath = 'skills/../outside/SKILL.md';
  await writeManifest(root, manifest);
  const result = runValidator(validator, root);
  assert.notEqual(result.status, 0);
  assert.match(result.stderr, /dot-segments/);
});

test('rejects a skill file symlink that resolves outside its skill directory', async t => {
  const { root, validator, skillDir } = await createWorkspace(t);
  const externalFile = path.join(root, 'outside-skill.md');
  const skillFile = path.join(skillDir, 'SKILL.md');
  await writeFile(externalFile, '# Outside skill\n', 'utf8');
  await unlink(skillFile);
  try {
    await symlink(externalFile, skillFile);
  } catch (error) {
    if (['EPERM', 'EACCES', 'ENOTSUP'].includes(error.code)) {
      t.skip('Symlink creation is not permitted in this environment');
      return;
    }
    throw error;
  }

  const result = runValidator(validator, root);
  assert.notEqual(result.status, 0);
  assert.match(result.stderr, /resolves outside its allowed directory/);
});

test('rejects a dependency path that escapes the skill directory', async t => {
  const { root, validator } = await createWorkspace(t);
  const manifest = validManifest();
  manifest.skills[0].dependencies = ['../../outside.txt'];
  await writeManifest(root, manifest);
  const result = runValidator(validator, root);
  assert.notEqual(result.status, 0);
  assert.match(result.stderr, /dot-segments/);
});
