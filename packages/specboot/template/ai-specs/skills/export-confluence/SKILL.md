---
name: export-confluence
description: Export project Markdown documentation from docs/ into Confluence-ready Markdown, vector SVG diagrams, and Word (.docx) files for manual upload to a client-hosted Confluence instance. Strips YAML frontmatter, adds Git traceability banners, renders Mermaid diagrams to SVG via mermaid-cli (mmdc.cmd), and converts documents via Pandoc on Windows 11.
author: LIDR.co (Modern Java 25 Edition)
version: 1.2.0
---

# export-confluence Skill

Prepare `docs/` Markdown files for manual upload to a client-hosted Confluence instance while keeping Git (`docs/`) as the single source of truth (**Docs-as-Code**).

## When to Use

- When the user invokes `/export-confluence` (with optional arguments like a version label, `-DiagramFormat svg|png`, `-TopLevelOnly`, `-SkipDocx`, `-SkipMermaid`, or `-ReferenceDoc`).
- After running `/update-docs` or `/archive` when documentation must be handed over or uploaded manually to a client's Confluence space.
- When generating `.docx` files for Confluence's **Import Word Document** feature or cleaned Markdown + vector `.svg` diagrams for Confluence Cloud.

## Workflow

### Step 1 — Pre-Flight Check

1. Verify `ai-specs/scripts/export-confluence.ps1` exists at the repository root.
2. Check if there are uncommitted changes in `docs/` (mention it in the final report if so, since the traceability banner records the current Git short commit).
3. Parse any user-supplied options from `$ARGUMENTS`:
   - Version label (e.g., `1.2.0` -> `-Version "1.2.0"`). If omitted, the script defaults to the current Git branch.
   - Diagram format: defaults to **SVG** (`-DiagramFormat svg`), rendering all ```` ```mermaid ```` blocks automatically into `dist/confluence/assets/*.svg` via `mmdc.cmd` (with automatic Edge/Chrome fallback if Puppeteer Chromium is unavailable).
   - Subdirectories: `docs/` subdirectories (excluding `templates/`) are scanned recursively by default; pass `-TopLevelOnly` if only top-level `docs/*.md` files are desired.
   - Custom corporate Word template (`-ReferenceDoc "<path>"`) if provided.
   - Markdown-only mode (`-SkipDocx`) if Pandoc is unavailable or `.docx` is not needed.

### Step 2 — Run the Export Script (Windows 11 PowerShell)

**ALWAYS** invoke with `-ExecutionPolicy Bypass` on Windows 11 so corporate policies or OneDrive never block `export-confluence.ps1`:

```powershell
# Standard export (cleaned Markdown + vector SVG diagrams + Pandoc .docx)
powershell -ExecutionPolicy Bypass -File .\ai-specs\scripts\export-confluence.ps1

# With explicit release version
powershell -ExecutionPolicy Bypass -File .\ai-specs\scripts\export-confluence.ps1 -Version "<version>"
```

### Step 3 — Verify Generated Artifacts & Report

Inspect the output directories and report concisely to the user:

1. **Cleaned Markdown (Confluence Cloud copy/paste):** `dist/confluence/md/`
2. **Word Documents (Confluence "Import Word Document"):** `dist/confluence/docx/` (includes embedded diagram images automatically even when `rsvg-convert` is not installed on Windows).
3. **Vector SVG Diagrams:** `dist/confluence/assets/*.svg` (ready to drag/upload directly into Confluence Cloud pages).
4. **Warnings to highlight:**
   - If `pandoc` is missing, instruct the user to install it via `winget install JohnMacFarlane.Pandoc`.
   - If `mmdc.cmd` is missing and Mermaid blocks were found (e.g., in `docs/data-model.md`), instruct the user to install `npm install -g @mermaid-js/mermaid-cli` so diagrams render automatically as `.svg`.

## Confluence-Friendly Authoring Rules

When editing `docs/*.md` prior to export:
- Use standard GitHub Flavored Markdown (GFM) headings, bullet lists, fenced code blocks, and pipe tables.
- Fence diagrams with ```` ```mermaid ```` so `export-confluence.ps1` automatically compiles them to vector `.svg`.
- Avoid raw HTML layouts or complex footnotes that break Confluence Word import.
- Keep `dist/` in `.gitignore` so exported artifacts are never committed to Git.
