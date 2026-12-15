---
name: export-confluence
description: Export project Markdown documentation from docs/ into Confluence-ready Markdown and Word (.docx) files for manual upload to a client-hosted Confluence instance. Strips YAML frontmatter, adds Git traceability banners, optionally renders Mermaid diagrams to PNG, and converts documents via Pandoc on Windows 11.
author: LIDR.co (Modern Java 25 Edition)
version: 1.0.0
---

# export-confluence Skill

Prepare `docs/` Markdown files for manual upload to a client-hosted Confluence instance while keeping Git (`docs/`) as the single source of truth (**Docs-as-Code**).

## When to Use

- When the user invokes `/export-confluence` (with optional arguments like a version label, `-RenderMermaid`, `-SkipDocx`, or `-ReferenceDoc`).
- After running `/update-docs` or `/archive` when documentation must be handed over or uploaded manually to a client's Confluence space.
- When generating `.docx` files for Confluence's **Import Word Document** feature or cleaned Markdown for Confluence Cloud copy/paste.

## Workflow

### Step 1 — Pre-Flight Check

1. Verify `ai-specs/scripts/export-confluence.ps1` exists at the repository root.
2. Check if there are uncommitted changes in `docs/` (mention it in the final report if so, since the traceability banner records the current Git short commit).
3. Parse any user-supplied options from `$ARGUMENTS`:
   - Version label (e.g., `1.2.0` -> `-Version "1.2.0"`). If omitted, the script defaults to the current Git branch.
   - Mermaid rendering (`-RenderMermaid`) if the user wants ```` ```mermaid ```` diagrams pre-rendered to PNG via `mmdc`.
   - Custom corporate Word template (`-ReferenceDoc "<path>"`) if provided.
   - Markdown-only mode (`-SkipDocx`) if Pandoc is unavailable or `.docx` is not needed.

### Step 2 — Run the Export Script (Windows 11 PowerShell)

Execute from the repository root:

```powershell
# Standard export (cleaned Markdown + Pandoc .docx)
.\ai-specs\scripts\export-confluence.ps1

# With explicit version and Mermaid diagram rendering
.\ai-specs\scripts\export-confluence.ps1 -Version "<version>" -RenderMermaid
```

> **Windows 11 Corporate ExecutionPolicy fallback:** If PowerShell blocks script execution, run:
> ```powershell
> powershell -ExecutionPolicy Bypass -File .\ai-specs\scripts\export-confluence.ps1
> ```

### Step 3 — Verify Generated Artifacts & Report

Inspect the output directories and report concisely to the user:

1. **Cleaned Markdown (Confluence Cloud copy/paste):** `dist/confluence/md/`
2. **Word Documents (Confluence "Import Word Document"):** `dist/confluence/docx/`
3. **Rendered Diagrams (if `-RenderMermaid` was used):** `dist/confluence/assets/`
4. **Warnings to highlight:**
   - If `pandoc` is missing, instruct the user to install it via `winget install JohnMacFarlane.Pandoc`.
   - If unrendered Mermaid blocks were detected (e.g., in `docs/data-model.md`), remind the user that Confluence needs a Mermaid plugin or to re-run with `-RenderMermaid` after installing `npm install -g @mermaid-js/mermaid-cli`.

## Confluence-Friendly Authoring Rules

When editing `docs/*.md` prior to export:
- Use standard GitHub Flavored Markdown (GFM) headings, bullet lists, fenced code blocks, and pipe tables.
- Avoid raw HTML layouts or complex footnotes that break Confluence Word import.
- Keep `dist/` in `.gitignore` so exported artifacts are never committed to Git.
