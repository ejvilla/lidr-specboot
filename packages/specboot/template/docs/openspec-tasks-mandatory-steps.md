---
description: Mandatory checklist and execution rules when creating or executing OpenSpec tasks.md files during /ff and /apply.
alwaysApply: true
---

# OpenSpec `tasks.md` Mandatory Steps & Atomic Commit Rules

## 1. Authoring `tasks.md` (`/ff` / `opsx:ff`)

- **Vertical Slices Only:** Group each task (`1.1`, `1.2`, `2.1`, ...) so it delivers a complete, compilable, and unit-testable slice (production class + its unit test), avoiding broken intermediate states.
- **Explicit Verification Command:** Every implementation task must state the exact Maven Wrapper check required before closing it (e.g., `.\mvnw.cmd spotless:apply test-compile test`).
- **Documentation & Export Tasks:** Include explicit tasks prior to `/archive` to update `docs/`, `README.md`, and run `/export-confluence` when manual Confluence delivery applies.

## 2. Executing `tasks.md` (`/apply` / `opsx:apply`)

For **every single task** in `openspec/changes/<change-id>/tasks.md`, execute this exact loop:

1. **Verify Feature Branch:** Confirm you are on `feat/<change-id>` (or `fix/<change-id>`), never on `main` or `develop`.
2. **TDD Implementation:** Write the failing test first, implement the minimal clean solution, and refactor.
3. **Run Green Gate:** Execute `.\mvnw.cmd spotless:apply test-compile test` (or `./mvnw` on Unix/CI) and verify zero errors.
4. **Update `tasks.md` & Commit Atomically:**
   - Mark `- [x] <task-id> <task description>` in `tasks.md`.
   - Stage only the files modified/created for `<task-id>` plus `tasks.md`.
   - Commit using Conventional Commits with OpenSpec trailers:
     ```text
     <type>(<change-id>): <concise task summary>

     OpenSpec-Change: <change-id>
     OpenSpec-Task: <task-id>
     ```
   - Record the short commit SHA at the end of the task item in `tasks.md` (e.g., `- [x] 1.1 Add domain validation (`9f8e7d6`)`).
5. **Proceed to Next Task:** Never batch multiple unverified tasks into a single commit.
