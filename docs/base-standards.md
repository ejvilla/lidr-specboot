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

## 8. Atomic Commit-Per-Task Discipline (`/apply` Execution)

To keep code diffs short, auditable, and reversible throughout the lifecycle of every requirement, agents executing `/apply` (or `opsx:apply`) MUST bind each completed task in `tasks.md` to an atomic Git commit:

1. **Branch / Worktree Isolation:** Never commit task increments directly to `main` or `develop`. Ensure a dedicated feature/change branch (`feat/<change-id>` or `fix/<change-id>`) or Git worktree (`using-git-worktrees`) is active before editing code.
2. **Vertical-Slice Tasks:** When generating `tasks.md` in `/ff`, structure each numbered task (`1.1`, `1.2`, `2.1`, ...) as a self-contained, compilable, testable behavior rather than isolated empty skeletons.
3. **Green-Commit Gate:** Before committing a task, run formatting, compilation, and tests (`.\mvnw.cmd spotless:apply test-compile test` on Windows 11, or `./mvnw spotless:apply test-compile test` on Unix/CI). Never create a commit with compilation errors or failing tests.
4. **One Atomic Commit per Completed Task (`[x]`):** Immediately after a task passes verification:
   - Mark the task `- [x] <task-id> <description>` in `openspec/changes/<change-id>/tasks.md`.
   - Stage ONLY the files belonging to that task and `tasks.md`.
   - Create a Conventional Commit referencing the OpenSpec change and task ID:
     ```text
     <type>(<change-id>): <concise task summary>

     OpenSpec-Change: <change-id>
     OpenSpec-Task: <task-id>
     ```
   - Append the resulting short commit hash (`<short-sha>`) to the completed line in `tasks.md` (e.g., `- [x] 1.2 Implement payment validation (`a1b2c3d`)`) and amend/record cleanly so developers can inspect each task's diff (`git show <sha>`).
5. **Post-Review Hardening Separation:** Fixes or extra tests added during `/verify` or `/adversarial-review` (such as killing Pitest mutants) MUST be committed separately (`test(<change-id>): ...` or `fix(<change-id>): ...`) so original implementation commits remain distinct from hardening commits.
6. **PR Merge Strategy:** Developers inspect short task commits on the feature branch during development; when closing the PR into `main`, use Rebase/Merge to preserve task-level traceability or Squash & Merge if team policy requires one commit per requirement.
