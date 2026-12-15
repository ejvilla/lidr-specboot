---
mode: agent
description: Export docs/ Markdown files into Confluence-ready Markdown, vector SVG diagrams, and Word (.docx) files for manual upload to client Confluence.
---

Load and follow `ai-specs/skills/export-confluence/SKILL.md` to export the project documentation from `docs/` using:

`powershell -ExecutionPolicy Bypass -File .\ai-specs\scripts\export-confluence.ps1`

- Diagrams are rendered to vector **SVG** (`dist/confluence/assets/*.svg`) by default when `mermaid-cli` (`mmdc.cmd`) is installed.
- Pass any version, `-DiagramFormat`, `-TopLevelOnly`, `-SkipDocx`, `-SkipMermaid`, or `-ReferenceDoc` options requested by the user.
- Report the generated files in `dist/confluence/md/`, `dist/confluence/docx/`, and `dist/confluence/assets/` along with any Pandoc or Mermaid warnings.
