---
name: update-docs
description: Identify and update required technical documentation based on implemented changes, and optionally prepare Confluence-ready exports.
author: LIDR.co (Modern Java 25 Edition)
version: 1.1.0
---
# update-docs Skill

Use it when technical documentation needs to be reviewed and updated after code, architecture, or workflow changes.

## Instructions

1. Follow `docs/documentation-standards.md` to identify and update all affected files in `docs/`, `README.md`, and `README.es.md`.
2. Ensure updated Markdown files remain Confluence-friendly (standard GFM tables, clean headings, no raw HTML layouts).
3. If the project publishes documentation manually to a client Confluence instance, remind the user (or run if requested) `/export-confluence` (`.\ai-specs\scripts\export-confluence.ps1`) to regenerate `dist/confluence/md/` and `dist/confluence/docx/`.
