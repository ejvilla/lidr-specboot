---
mode: agent
description: Export docs/ Markdown files into Confluence-ready Markdown and Word (.docx) files for manual upload to client Confluence.
---

Load and follow `ai-specs/skills/export-confluence/SKILL.md` to export the project documentation from `docs/` using `.\ai-specs\scripts\export-confluence.ps1`.

- Pass any version, `-RenderMermaid`, `-SkipDocx`, or `-ReferenceDoc` options requested by the user.
- Report the generated files in `dist/confluence/md/` and `dist/confluence/docx/` along with any Pandoc or Mermaid warnings.
