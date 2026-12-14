---
name: sync-agent-symlinks
description: Analyze and synchronize agent skill, rule, and workflow exposure after ai-specs or docs changes. Keeps Antigravity (.agent), GitHub Copilot (.github), Cursor (.cursor), and Claude (.claude) aligned on Windows 11 and Unix.
author: LIDR.co (Adapted for Multi-Agent & Windows 11)
version: 2.0.0
---

# sync-agent-symlinks Skill

Keep all agent-facing structures synchronized with `ai-specs/` and `docs/` as the single canonical source of truth.

## Scope and Safety Rules

- **Canonical Sources:**
  - Skills: `ai-specs/skills/*/SKILL.md`
  - Agents: `ai-specs/agents/*.md`
  - Backend standards: `docs/backend-standards.md`
- **Mirror Targets:**
  - **Antigravity:** `.agent/skills/`, `.agent/rules/backend-standards.md`, `.agent/workflows/backend-developer.md`
  - **GitHub Copilot:** `.github/agents/backend-developer.agent.md` (alongside `.github/copilot-instructions.md` and `.github/instructions/java-backend.instructions.md`)
  - **Cursor:** `.cursor/skills/`
  - **Claude:** `.claude/skills/`
- Never overwrite or delete real non-link directories automatically; report them as conflicts.

## Windows 11 Execution (Primary)

Run the PowerShell synchronization script from the repository root:

```powershell
# Default: Directory Junctions (no admin required) + File SymbolicLinks (auto-fallback to copy)
.\ai-specs\scripts\sync-agents.ps1

# Restricted Windows environments (no Developer Mode): pure copy mode
.\ai-specs\scripts\sync-agents.ps1 -CopyMode
```

## Unix / Git Bash Execution

Use relative symlinks (`ln -s ../../ai-specs/skills/<skill-name> <mirror>/<skill-name>`) across `.agent/skills`, `.claude/skills`, and `.cursor/skills`, plus rule/workflow links for `.agent` and `.github/agents`.

## Verification Checklist

- [ ] Every canonical skill in `ai-specs/skills/` resolves validly in `.agent/skills`, `.claude/skills`, and `.cursor/skills`.
- [ ] No orphan junctions/symlinks pointing to removed skills remain.
- [ ] `docs/backend-standards.md` and `ai-specs/agents/backend-developer.md` are exposed to Antigravity (`.agent/`) and GitHub Copilot (`.github/`).
- [ ] Any real directory conflicts are reported without data loss.
