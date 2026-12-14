---
description: This document contains all development rules and guidelines for this project, applicable to all AI agents (Antigravity, GitHub Copilot, Cursor, Claude, Codex, Gemini, etc.).
alwaysApply: true
---

## 1. Core Principles

- **Small tasks, one at a time**: Always work in baby steps, one at a time. Never go forward more than one step.
- **Test-Driven Development**: Start with failing tests for any new functionality (TDD), according to the task details.
- **Type Safety**: All code must be fully typed and null-safe.
- **Clear Naming**: Use clear, descriptive names for all variables, types, and functions.
- **Incremental Changes**: Prefer incremental, focused changes over large, complex modifications.
- **Question Assumptions**: Always question assumptions and inferences.
- **Pattern Detection**: Detect and highlight repeated code patterns.

## 2. Language Standards
- **English Only**: All technical artifacts must always use English, including:
    - Code (variables, functions, classes, comments, error messages, log messages)
    - Documentation (README, guides, API docs, standards)
    - Jira tickets (titles, descriptions, comments)
    - Data schemas and database names
    - Configuration files and scripts
    - Git commit messages
    - Test names and descriptions

## 3. Specific Standards

For detailed standards and guidelines specific to different areas of the project, refer to:

- [Backend Standards](./backend-standards.md) - Modern Java 25 LTS, Maven, conditional Spring Boot 4.2+, Hexagonal Architecture, testing, and security
- [Frontend Standards](./frontend-standards.md) - Frontend components, UI/UX guidelines, and architecture (when applicable)
- [Documentation Standards](./documentation-standards.md) - Technical documentation structure, formatting, and maintenance guidelines
- [OpenSpec Tasks Mandatory Steps](./openspec-tasks-mandatory-steps.md) - Required checklist and execution rules when creating or updating OpenSpec `tasks.md` files

## 4. Project Skills

- Skills live in `ai-specs/skills`.
- When a request matches a skill, load and follow the corresponding `SKILL.md` automatically before continuing.
- Also load any referenced files in the skill folder (for example, `references/*.md`) when the skill requires them.

## 5. Planning Reasoning Requirement (Multi-Agent)

Planning workflows (`enrich-us`, `openspec-ff-change`, `openspec-continue-change`) should run with a high-reasoning model:
- **Antigravity / GitHub Copilot / Cursor**: Use the highest reasoning model available in the IDE for planning steps, then switch back to a fast coding model for implementation.
- **Claude Code (optional)**: If running inside Claude Code, you may toggle `.claude/settings.json` (`"model": "claude-opus-4-7"` for planning, standard model for implementation). Do not require `.claude/settings.json` in other IDEs.

## 6. Symlink Integrity, Multi-Agent Portability & Windows 11 Support

- **Canonical Source**: Keep reusable artifacts in `ai-specs/` and `docs/` as the canonical source.
- **Agent-Specific Mirror Targets**:
  - **Antigravity**: `.agent/skills/`, `.agent/rules/`, `.agent/workflows/`
  - **GitHub Copilot**: `.github/copilot-instructions.md`, `.github/instructions/`, `.github/agents/`
  - **Cursor**: `.cursor/skills/`, `.cursor/agents/`
  - **Claude**: `.claude/skills/`, `.claude/agents/`
- **Windows 11 Compatibility**: On Windows 11, prefer Directory Junctions for skill directories and SymbolicLinks (with Developer Mode enabled) or `-CopyMode` via `.\ai-specs\scripts\sync-agents.ps1`.
- **Update Safety**: Whenever a file is renamed, moved, or its suffix changes, run `.\ai-specs\scripts\sync-agents.ps1` (Windows) or update symlinks before considering the change complete.
- **Completion Gate**: A change is incomplete if it leaves broken symlinks/junctions, stale targets, or diverging copies across agent-specific folders.

## 7. Mandatory OpenSpec Artifact Updates for Post-Apply Changes

When a new fix/change request appears after `opsx:apply` (or `/apply`) and before `opsx:archive` (or `/archive`), agents must treat it as a spec update first, not as an informal "fix this quickly". Documentation is the source of truth.

Required order:

1. Update the current OpenSpec change artifacts that are affected (scenarios, requirements/specs, and `tasks.md`). Integrate new requirements into the proper design section rather than appending ad-hoc "bugfix" sections.
2. If artifact regeneration is needed, run the corresponding OpenSpec step (`opsx:continue`, `opsx:ff`, or equivalent) before coding.
3. Implement code only after artifacts reflect the new request.
4. Re-run verification against the updated artifacts before archiving.
