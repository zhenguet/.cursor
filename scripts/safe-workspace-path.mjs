import { lstatSync, realpathSync } from 'node:fs';
import path from 'node:path';

function assertInside(root, target, label) {
  const relative = path.relative(root, target);
  if (!relative || relative === '..' || relative.startsWith(`..${path.sep}`) || path.isAbsolute(relative)) {
    throw new Error(`${label} must resolve to a file inside the workspace: ${target}`);
  }
  return relative;
}

export function resolveWorkspacePath(rootPath, inputPath, label = 'Path') {
  if (typeof inputPath !== 'string' || inputPath.trim() === '') {
    throw new Error(`${label} must be a non-empty workspace-relative path.`);
  }
  if (path.isAbsolute(inputPath) || /^[A-Za-z]:[\\/]/.test(inputPath) || inputPath.startsWith('\\\\')) {
    throw new Error(`${label} must be workspace-relative: ${inputPath}`);
  }
  if (inputPath.split(/[\\/]+/).some(segment => segment === '.' || segment === '..')) {
    throw new Error(`${label} must not contain dot-segments: ${inputPath}`);
  }
  const root = realpathSync(rootPath);
  const resolved = path.resolve(root, inputPath);
  const relative = assertInside(root, resolved, label);
  assertNoSymlinkPath(root, resolved, label);
  return { resolved, relative: relative.split(path.sep).join('/') };
}

export function assertNoSymlinkPath(rootPath, targetPath, label = 'Path') {
  const root = realpathSync(rootPath);
  const resolved = path.resolve(targetPath);
  const relative = assertInside(root, resolved, label);
  let current = root;
  const segments = relative.split(path.sep);
  for (let index = 0; index < segments.length; index += 1) {
    current = path.join(current, segments[index]);
    let stat;
    try {
      stat = lstatSync(current);
    } catch (error) {
      if (error?.code === 'ENOENT') return;
      throw new Error(`Unable to inspect ${label} path component ${current}: ${error.message}`);
    }
    if (stat.isSymbolicLink()) {
      throw new Error(`${label} contains a symbolic link and is not allowed: ${current}`);
    }
    if (index < segments.length - 1 && !stat.isDirectory()) {
      throw new Error(`${label} parent is not a directory: ${current}`);
    }
  }
}
