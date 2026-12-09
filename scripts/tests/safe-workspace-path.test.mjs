import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, mkdir, rm, symlink, writeFile } from 'node:fs/promises';
import { realpathSync } from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { assertNoSymlinkPath, resolveWorkspacePath } from '../safe-workspace-path.mjs';

test('resolves an existing workspace-relative regular file', async t => {
  const root = await mkdtemp(path.join(os.tmpdir(), 'cursor-path-'));
  t.after(() => rm(root, { recursive: true, force: true }));
  await mkdir(path.join(root, 'plans'));
  await writeFile(path.join(root, 'plans', 'task.plan.md'), '# Plan');
  const result = resolveWorkspacePath(root, 'plans/task.plan.md');
  assert.equal(result.resolved, path.join(realpathSync(root), 'plans', 'task.plan.md'));
  assert.equal(result.relative, 'plans/task.plan.md');
});

test('rejects traversal and absolute paths', async t => {
  const root = await mkdtemp(path.join(os.tmpdir(), 'cursor-path-'));
  t.after(() => rm(root, { recursive: true, force: true }));
  assert.throws(() => resolveWorkspacePath(root, '../outside'), /inside the workspace/);
  assert.throws(() => resolveWorkspacePath(root, path.join(root, 'outside')), /inside the workspace/);
});

test('rejects a symlink in an existing path component', async t => {
  const root = await mkdtemp(path.join(os.tmpdir(), 'cursor-path-'));
  t.after(() => rm(root, { recursive: true, force: true }));
  const outside = path.join(root, 'outside');
  const inside = path.join(root, 'inside');
  await mkdir(outside);
  await writeFile(path.join(outside, 'state.json'), '{}');
  await symlink(outside, inside);
  assert.throws(() => resolveWorkspacePath(root, 'inside/state.json'), /symbolic link/);
  assert.throws(() => assertNoSymlinkPath(root, path.join(inside, 'state.json')), /symbolic link/);
});
