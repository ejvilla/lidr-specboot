#!/usr/bin/env node

const fs = require('fs');
const path = require('path');

const TEMPLATE_DIR = path.join(__dirname, '..', 'template');
const isWindows = process.platform === 'win32';
const target = process.argv[2] ? path.resolve(process.argv[2]) : process.cwd();

const stats = { copied: [], skipped: [], linked: [], fallbackCopied: [], errors: [] };

function ensureDir(dir) {
  fs.mkdirSync(dir, { recursive: true });
}

function pathExists(p) {
  try { fs.lstatSync(p); return true; } catch { return false; }
}

function copyRecursive(src, dest) {
  ensureDir(dest);
  for (const entry of fs.readdirSync(src, { withFileTypes: true })) {
    if (entry.name === '.DS_Store') continue;
    const srcPath = path.join(src, entry.name);
    const destPath = path.join(dest, entry.name);
    if (entry.isDirectory()) {
      copyRecursive(srcPath, destPath);
    } else if (pathExists(destPath)) {
      stats.skipped.push(path.relative(target, destPath));
    } else {
      fs.copyFileSync(srcPath, destPath);
      stats.copied.push(path.relative(target, destPath));
    }
  }
}

function createLink(linkRelPath, symlinkTarget, isDir = false) {
  const full = path.join(target, linkRelPath);
  const absSource = path.resolve(path.dirname(full), symlinkTarget);
  ensureDir(path.dirname(full));

  if (pathExists(full)) {
    stats.skipped.push(`${linkRelPath} (already exists)`);
    return;
  }

  try {
    if (isWindows && isDir) {
      // Directory junctions do not require admin privileges on Windows 11
      fs.symlinkSync(absSource, full, 'junction');
    } else {
      fs.symlinkSync(symlinkTarget, full, isDir ? 'dir' : 'file');
    }
    stats.linked.push(`${linkRelPath} -> ${symlinkTarget}`);
  } catch (err) {
    if (isWindows && (err.code === 'EPERM' || err.code === 'EACCES') && fs.existsSync(absSource)) {
      try {
        if (isDir) {
          copyRecursive(absSource, full);
        } else {
          fs.copyFileSync(absSource, full);
        }
        stats.fallbackCopied.push(`${linkRelPath} (copied fallback on Windows)`);
      } catch (copyErr) {
        stats.errors.push(`${linkRelPath}: ${copyErr.message}`);
      }
    } else {
      stats.errors.push(`${linkRelPath}: ${err.message}`);
    }
  }
}

function main() {
  console.log('\n  lidr-specboot (Modern Java 25 / Multi-Agent)');
  console.log('  Augmented Spec-driven development powered by OpenSpec\n');
  console.log(`  Target:   ${target}`);
  console.log(`  Platform: ${process.platform}\n`);

  copyRecursive(TEMPLATE_DIR, target);

  for (const name of ['CLAUDE.md', 'AGENTS.md', 'codex.md', 'GEMINI.md']) {
    createLink(name, 'docs/base-standards.md', false);
  }

  const agentsDir = path.join(TEMPLATE_DIR, 'ai-specs', 'agents');
  const skillsDir = path.join(TEMPLATE_DIR, 'ai-specs', 'skills');
  const agents = fs.existsSync(agentsDir) ? fs.readdirSync(agentsDir).filter(f => !f.startsWith('.')) : [];
  const skills = fs.existsSync(skillsDir) ? fs.readdirSync(skillsDir).filter(f => !f.startsWith('.')) : [];

  // Claude & Cursor
  for (const tool of ['.claude', '.cursor']) {
    for (const agent of agents) {
      createLink(`${tool}/agents/${agent}`, `../../ai-specs/agents/${agent}`, false);
    }
    for (const skill of skills) {
      createLink(`${tool}/skills/${skill}`, `../../ai-specs/skills/${skill}`, true);
    }
  }

  // Antigravity (.agent)
  createLink('.agent/rules/backend-standards.md', '../../docs/backend-standards.md', false);
  for (const agent of agents) {
    createLink(`.agent/workflows/${agent}`, `../../ai-specs/agents/${agent}`, false);
  }
  for (const skill of skills) {
    createLink(`.agent/skills/${skill}`, `../../ai-specs/skills/${skill}`, true);
  }

  // GitHub Copilot (.github/agents)
  for (const agent of agents) {
    const baseName = agent.replace(/\.md$/i, '');
    createLink(`.github/agents/${baseName}.agent.md`, `../../ai-specs/agents/${agent}`, false);
  }

  console.log(`  Files copied     ${stats.copied.length}`);
  console.log(`  Links created    ${stats.linked.length}`);
  if (stats.fallbackCopied.length) {
    console.log(`  Windows copies   ${stats.fallbackCopied.length}`);
  }
  console.log(`  Skipped          ${stats.skipped.length}`);

  if (stats.errors.length) {
    console.log(`\n  Errors (${stats.errors.length}):`);
    for (const e of stats.errors) console.log(`    ! ${e}`);
  }

  console.log('\n  Next steps:');
  console.log('  1. Review docs/backend-standards.md (Java 25 LTS, Maven, conditional Spring Boot 4.2+)');
  if (isWindows) {
    console.log('  2. Optional: run .\\ai-specs\\scripts\\sync-agents.ps1 after adding new skills');
  }
  console.log('  3. openspec init');
  console.log('  4. /enrich-us  ->  /ff  ->  /apply\n');
}

main();
