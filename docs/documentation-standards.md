---
description: Standards and best practices for technical documentation in this project, including documentation structure, update processes, Confluence manual export, and language rules.
globs:
alwaysApply: true
---
# Rules and Patterns for Documentation and AI Specs

## Introduction
Technical documentation applies to all documentation relative to the project, such as the data model, README, API specs, operational manuals, and other Markdown docs describing how the project is structured, built, and operated.
AI specs refer to the documents that guide AI agents on how to behave, document, plan, and code, including team agreements, standards, and skills.

## General Rules
- **Language:** Write in English by default for greenfield projects (`docs/base-standards.md`). For legacy migration projects where `openspec/config.yaml` explicitly specifies Spanish (`es-419`), follow `openspec/config.yaml` precedence.
- **Docs-as-Code (Single Source of Truth):** Always maintain technical documentation in `docs/` inside Git. Never treat external wikis (such as client Confluence) as the primary editable source.

## Technical Documentation Update Process
Before making a commit or git push, or when asked to document a change, ALWAYS review which technical documentation should be updated:

1. Review all recent changes in the codebase.
2. Identify which documentation files need updates:
   - Data model changes -> update `docs/data-model.md`
   - API contract changes -> update `docs/api-spec.yml`
   - Toolchain, dependency, architecture, or installation changes -> update `docs/backend-standards.md`, `README.md`, and `README.es.md`
3. Update each affected file maintaining consistent formatting and structure.
4. Verify that all changes are accurately reflected in the documentation.
5. Report which files were updated and what changes were made.

## Confluence Manual Export (Client-Hosted Confluence)
When documentation must be uploaded manually to a client-hosted Confluence instance (without API tokens or MCP access):

- **Authoring for Confluence compatibility:**
  - Use standard GitHub Flavored Markdown (GFM): headings (`#`, `##`, `###`), bullet/numbered lists, pipe tables, and fenced code blocks.
  - Avoid raw HTML layouts or nested tables that break Confluence's Word import.
  - Fence diagrams cleanly with ```` ```mermaid ````.
- **Export command:** Run `/export-confluence` (or `.\ai-specs\scripts\export-confluence.ps1` on Windows 11) to generate clean deliverables under `dist/confluence/`:
  - `dist/confluence/md/` — Frontmatter-free Markdown with a Git traceability banner (ready for Confluence Cloud copy/paste).
  - `dist/confluence/docx/` — Word documents generated via Pandoc (ready for Confluence **Import Word Document**, supporting automatic subpage splitting by heading level).
  - `dist/confluence/assets/*.svg` — Vector SVG diagrams automatically rendered from ```` ```mermaid ```` blocks via `mermaid-cli` (`mmdc`), embedded into `.docx` and ready to drag/upload directly into Confluence Cloud.
- **Version Control Hygiene:** Never commit `dist/` to Git (keep `dist/` in `.gitignore`).

## AI Specs Continuous Improvement

This rule establishes a mandatory process for AI agents to:
* Learn from user feedback, guidance, and suggestions during interactions.
* Identify opportunities to improve existing Development Rules based on these learnings.
* Keep assistance aligned with evolving project needs and user expectations.

### Common Pitfalls to Avoid
* **Skipping Approval Process:** Applying rule modifications without explicit user review and approval first.
* **Unlinked Proposals:** Proposing rule changes without connecting them to specific user feedback or insights.
* **Imprecise Modifications:** Suggesting vague edits without identifying the exact file and section to update.
* **Scope Creep:** Updating multiple unrelated rules simultaneously beyond the feedback received.
* **Missing Update Confirmation:** Failing to notify the user after an approved rule update is applied.
