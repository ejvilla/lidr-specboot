# Specboot: Augmented Spec-Driven Development (Modern Java 25 Edition)

> 🌐 **Español:** Consulta la guía paso a paso en español en [`README.es.md`](./README.es.md).

![Specboot](https://drive.google.com/uc?export=view&id=1yic8hwSzSyQE6Zmf6__YNBcBvqiHMGEr)

Boot OpenSpec's Spec-Driven Development (SDD) workflow in any **Modern Java 25 + Maven** project (greenfield or legacy migration) and give consistent architectural superpowers to **Antigravity**, **GitHub Copilot**, **Cursor**, **Claude**, and **Gemini**.

This repository contains a portable set of development standards, Hexagonal Architecture rules, legacy migration templates, agent definitions, PowerShell/Bash automation scripts, and reusable AI skills designed to work seamlessly across multiple IDEs on **Windows 11** and **Unix/macOS**.

It is designed to work alongside [OpenSpec](https://github.com/Fission-AI/OpenSpec).

---

## 📁 Repository Structure

```text
.
├── .gitattributes                                # LF/CRLF rules for Windows 11, Spotless, and Maven Wrapper
├── .github/
│   ├── copilot-instructions.md                   # Global GitHub Copilot entry point
│   ├── instructions/
│   │   └── java-backend.instructions.md          # Scoped Copilot rules (**/*.java, **/pom.xml)
│   ├── agents/                                   # Copilot custom agent definitions (synced)
│   └── prompts/                                  # Copilot slash prompts (export-confluence.prompt.md)
├── .agent/                                       # Antigravity rules, workflows, and skills (synced)
├── .claude/                                      # Claude Code agents and skills (synced)
├── .cursor/                                      # Cursor agents and skills (synced)
├── docs/                                         # Single source of truth for technical standards
│   ├── base-standards.md                         # Core principles, TDD, English-only, multi-agent rules
│   ├── backend-standards.md                      # Java 25 LTS, Maven, conditional Spring Boot 4.2+, Hexagonal
│   ├── frontend-standards.md                     # Frontend standards (when applicable)
│   ├── documentation-standards.md                # Documentation structure and maintenance
│   ├── api-spec.yml                              # OpenAPI 3.1 contract specification
│   ├── data-model.md                             # Java 25 / PostgreSQL domain and data model
│   ├── development_guide.md                      # Local setup and workflow guide
│   └── templates/
│       ├── pom.xml                               # Baseline Java 25 Maven POM (with opt-in Spring Boot 4.2+)
│       └── openspec-config-legacy-java25.yaml    # OpenSpec template for legacy Java -> Java 25 migrations
├── ai-specs/
│   ├── agents/                                   # Canonical agent role definitions (backend-developer.md, etc.)
│   ├── scripts/
│   │   ├── sync-agents.ps1                       # Windows 11 multi-agent sync (Junctions / -CopyMode / -LegacyMigration)
│   │   ├── code_review.ps1                       # Windows 11 Maven quality gate & AI review pipeline
│   │   ├── export-confluence.ps1                 # Windows 11 Confluence manual export (cleaned MD + SVG diagrams + Pandoc DOCX)
│   │   └── code_review.sh                        # Unix/Git Bash review script
│   └── skills/                                   # Canonical reusable skills (mutation-testing, setup-legacy-migration, export-confluence, etc.)
├── packages/specboot/                            # CLI installer (`bin/init.js`) + mirrored `template/`
├── AGENTS.md                                     # Generic agent entry point -> docs/base-standards.md
├── CLAUDE.md                                     # Claude/Cursor entry point -> docs/base-standards.md
├── codex.md                                      # Codex/Copilot entry point -> docs/base-standards.md
├── init-project.ps1                              # Interactive Windows 11/PowerShell project initializer (invokable by path)
├── init-project.sh                               # Interactive Bash/Git Bash/Unix project initializer (invokable by path)
└── GEMINI.md                                     # Gemini/Antigravity entry point -> docs/base-standards.md
```

---

## 🤖 Multi-Agent Support (Windows 11 & Unix)

All standards live in `docs/` and `ai-specs/` as the **single source of truth**, and are exposed to each IDE automatically:

| Tool / IDE | Entry Point & Mirror Paths |
| :--- | :--- |
| **Antigravity** | `GEMINI.md`, `AGENTS.md`, `.agent/rules/`, `.agent/workflows/`, `.agent/skills/` |
| **GitHub Copilot** | `.github/copilot-instructions.md`, `.github/instructions/java-backend.instructions.md`, `.github/agents/` |
| **Cursor** | `CLAUDE.md`, `AGENTS.md`, `.cursor/agents/`, `.cursor/skills/` |
| **Claude Code** | `CLAUDE.md`, `.claude/agents/`, `.claude/skills/` |

---

## 🚀 Step-by-Step Installation in a Java Project

### Prerequisites

Before installing Specboot into a target project, verify you have:

* **Java 25 LTS** (`java -version`)
* **Apache Maven** (`mvn -version`) — required once to generate the Maven Wrapper (`mvnw.cmd` / `mvnw`)
* **Node.js `20.19.0` or higher** (`node -v`) — required for OpenSpec and the `specboot` CLI installer
* **Git** (`git --version`)
* **Docker Desktop** (or Podman) — required for integration tests with **Testcontainers** (`verify`)
* **Pandoc** *(optional)* — `winget install JohnMacFarlane.Pandoc`, used by `/export-confluence` to generate `.docx` files for Confluence **Import Word Document**
* **mermaid-cli** *(optional, recommended for diagrams)* — `npm install -g @mermaid-js/mermaid-cli`, automatically renders ```` ```mermaid ```` blocks to vector **SVG** (`dist/confluence/assets/*.svg`) during `/export-confluence`

---

### Recommended: Interactive Initializer (`init-project.ps1` / `init-project.sh`)

You can initialize any target project (Greenfield Java 25 or Legacy Migration) from an interactive menu by invoking the root script by path from your target project directory:

**Windows 11 (PowerShell):**
```powershell
# One-time unblock in lidr-specboot2 root
Unblock-File -Path "C:\path\to\lidr-specboot2\init-project.ps1"

# Invoke from your target project directory
cd C:\path\to\your-java-project
& "C:\path\to\lidr-specboot2\init-project.ps1"

# Or pass the target path directly (with corporate ExecutionPolicy bypass)
powershell -ExecutionPolicy Bypass -File "C:\path\to\lidr-specboot2\init-project.ps1" -TargetPath "C:\path\to\your-java-project"
```

**Git Bash / WSL / Linux / macOS:**
```bash
# One-time executable permission
chmod +x /path/to/lidr-specboot2/init-project.sh

# Invoke from your target project directory (or pass path as $1)
cd /path/to/your-java-project
/path/to/lidr-specboot2/init-project.sh
```

The interactive menu lets you toggle **Greenfield vs. Legacy (`--legacy`)**, `openspec init`, **OneDrive-safe `-CopyMode`** (auto-detected on OneDrive paths), baseline `pom.xml`, Maven Wrapper (`mvn wrapper:wrapper`), `.gitignore` updates (`dist/` + copy-mode mirrors), automatic **`mermaid-cli` (`mmdc`)** installation for SVG diagram export, and an initial Maven check—or use quick presets **`[G]`** (Greenfield) and **`[L]`** (Legacy).

If you prefer manual step-by-step execution, follow Steps 1–5 below.

---

### Step 1: Install and Initialize OpenSpec

Install OpenSpec globally (only needed once per machine):

```powershell
npm install -g @fission-ai/openspec@latest
```

Navigate to your target project root and initialize OpenSpec:

```powershell
cd C:\path\to\your-java-project
openspec init
```

---

### Step 2: Install Specboot into Your Project

Run the Specboot CLI installer from your target project root:

```powershell
# Standard greenfield Java 25 project (Windows 11 PowerShell)
node "C:\path\to\lidr-specboot2\packages\specboot\bin\init.js" .

# Legacy Java application migration to Java 25 LTS (auto-installs openspec/config.yaml + precedence rules)
node "C:\path\to\lidr-specboot2\packages\specboot\bin\init.js" . --legacy
```

*(If published to your npm registry, you can also run `npx @lidr/lidr-specboot` or `npx @lidr/lidr-specboot --legacy`).*

What `init.js` does automatically:
1. Copies `docs/`, `ai-specs/`, `.github/`, and templates without overwriting existing files.
2. Creates links for `AGENTS.md`, `CLAUDE.md`, `codex.md`, and `GEMINI.md`.
3. Exposes agents and skills to **Antigravity** (`.agent/`), **GitHub Copilot** (`.github/agents/`), **Cursor** (`.cursor/`), and **Claude** (`.claude/`).
4. Uses **Directory Junctions** on Windows 11 (no admin rights required) with automatic copy fallback if Windows Developer Mode is disabled.
5. With `--legacy`, backs up any existing `openspec/config.yaml` to `openspec/config.yaml.bak`, installs `docs/templates/openspec-config-legacy-java25.yaml` as `openspec/config.yaml`, and appends the legacy precedence clause to `.github/copilot-instructions.md`.

---

### Step 3: Synchronize Agents & Skills (Windows 11)

On Windows 11, unblock the downloaded PowerShell scripts once and run the synchronizer:

```powershell
# 1. Unblock PowerShell scripts (removes Mark-of-the-Web warning)
Unblock-File -Path .\ai-specs\scripts\*.ps1

# 2. Synchronize skills, rules, and agents
# Standard local folder (e.g., C:\dev\my-project):
.\ai-specs\scripts\sync-agents.ps1

# Inside a OneDrive-synced folder (avoids OneDrive ReparsePoint/Junction conflicts):
.\ai-specs\scripts\sync-agents.ps1 -CopyMode

# Optional: also apply legacy migration OpenSpec config after installation
.\ai-specs\scripts\sync-agents.ps1 -CopyMode -LegacyMigration
```

> **Corporate ExecutionPolicy note:** If PowerShell still blocks script execution due to an organizational policy, run it with `-ExecutionPolicy Bypass`:
> ```powershell
> powershell -ExecutionPolicy Bypass -File .\ai-specs\scripts\sync-agents.ps1 -CopyMode
> ```

> **OneDrive `.gitignore` tip:** When using `-CopyMode`, add `.agent/skills/`, `.claude/skills/`, and `.cursor/skills/` to your `.gitignore` so you only version the canonical copies under `ai-specs/skills/`.

---

### Step 4: Set Up Maven, Java 25, and the Maven Wrapper

1. **Greenfield projects — Create or update `pom.xml`:**
   ```powershell
   Copy-Item ".\docs\templates\pom.xml" ".\pom.xml"
   ```
   * Update `<groupId>`, `<artifactId>`, and `<name>` to match your project.
   * **Spring Boot 4.2+ (Optional):** The baseline `pom.xml` is pure Java 25 (zero Spring dependencies). Uncomment the **Spring Boot 4.2+ & Spring Modulith** blocks inside `pom.xml` only when building a REST API, microservice, or JPA/Flyway service.
2. **Legacy migration projects:** Keep your existing `pom.xml` and ask your coding agent to run the **`setup-legacy-migration`** skill so it inspects your real `pom.xml` and customizes the `[PERSONALIZAR]` sections of `openspec/config.yaml`.
3. **Generate the Maven Wrapper (`mvnw.cmd` and `mvnw`):**
   ```powershell
   mvn wrapper:wrapper
   ```

---

### Step 5: Verify the Installation

Run the Maven quality gate script from your project root:

```powershell
# Windows 11 (PowerShell)
.\ai-specs\scripts\code_review.ps1 -ApplyFormat -SkipAiReview
```

```bash
# Git Bash / Linux / macOS / CI
./mvnw spotless:apply test-compile
./mvnw test
```

**Expected verification signals:**
* Maven compiles cleanly with Java 25 (`<release>25</release>`) and Spotless passes.
* Opening your project in **Antigravity** loads `.agent/rules/backend-standards.md` and `.agent/skills/`.
* Opening any `.java` or `pom.xml` file in **GitHub Copilot** automatically applies `.github/instructions/java-backend.instructions.md`.
* `.gitattributes` keeps `LF` for Java/Markdown/`mvnw` and `CRLF` for `.cmd`/`.ps1` files.

---

## 💡 Project Lifecycle: Official OpenSpec Workflow

Every feature or legacy migration increment follows the same official OpenSpec command lifecycle, extended with Java 25 quality gates and manual Confluence export:

| Stage | Command / Skill | What Happens in Your Java 25 Setup |
| :--- | :--- | :--- |
| **1. Refine** | `/enrich-us` *(optional)* | Turns a vague user story or ticket into clear requirements and acceptance criteria. |
| **2. Propose & Design** | `/new` → `/ff` | Generates `proposal`, `design`, `specs`, and `tasks.md` applying `docs/backend-standards.md` (or `openspec/config.yaml` with precedence in legacy migrations). |
| **3. Implement** | `/apply` | Implements task by task with TDD (`.\mvnw.cmd` / `./mvnw`), creating an **atomic Git commit + short SHA in `tasks.md`** per completed task so diffs stay small and auditable. |
| **4. Verify** | `/verify` + `code_review.ps1` | Validates against specs and runs `.\ai-specs\scripts\code_review.ps1 -ApplyFormat -FullVerify` (Spotless, ArchUnit, Testcontainers or JaCoCo ≥ 90%). |
| **5. Red-Team Review** | `/adversarial-review` | Independent code audit + targeted **Pitest** mutation testing (`mutation-testing`). |
| **6. Update Docs** | `/update-docs` | Updates `docs/`, `README.md`, and operational manuals in Confluence-friendly Markdown. |
| **7. Export to Confluence** | `/export-confluence` | Runs `export-confluence.ps1` to generate `dist\confluence\md\` and `dist\confluence\docx\` ready for manual upload. |
| **8. Close** | `/archive` → `/commit` | Archives the completed OpenSpec change and creates focused commit(s) / PR. |

### Greenfield vs. Legacy Migration During the Lifecycle

The OpenSpec commands are **identical** in both modes; only the active architectural context changes:

* **Greenfield (`init.js .`):** Agents follow `docs/backend-standards.md` (Hexagonal Architecture, PostgreSQL + Flyway, English-only documentation).
* **Legacy Migration (`init.js . --legacy` + `setup-legacy-migration`):** The precedence clause ensures `openspec/config.yaml` overrides generic greenfield rules—preserving your existing architecture (e.g., Quartz + Strategy + Services + DAOs), keeping the existing database untouched, and writing specs/docs in Latin American Spanish (`es-419`).

---

## 📄 Manual Export to Client Confluence (`/export-confluence`)

Technical documentation always lives in `docs/` inside Git (**Docs-as-Code**). When uploading manually to a client-hosted Confluence instance, invoke `/export-confluence` in **Antigravity**, **GitHub Copilot**, or **Cursor**, or run the script directly:

```powershell
# Standard export: cleaned Markdown (dist\confluence\md\) + vector SVG diagrams (dist\confluence\assets\) + Word .docx (dist\confluence\docx\)
.\ai-specs\scripts\export-confluence.ps1 -Version "1.0.0"

# Skip diagram rendering if needed
.\ai-specs\scripts\export-confluence.ps1 -Version "1.0.0" -SkipMermaid

# Apply a client corporate Word template
.\ai-specs\scripts\export-confluence.ps1 -Version "1.0.0" -ReferenceDoc ".\docs\templates\corporate-style.docx"
```

* **Confluence Cloud:** Copy/paste from `dist\confluence\md\<file>.md` (frontmatter stripped, Git traceability banner added) or import `.docx`.
* **Confluence Data Center / long documents:** Use **Import Word Document** with `dist\confluence\docx\<file>.docx`.
* **Mermaid Diagrams in Confluence Cloud (Vector SVG):** Confluence Cloud does **not** render ```` ```mermaid ```` blocks natively without a client-installed Marketplace plugin. With `mermaid-cli` installed (`npm install -g @mermaid-js/mermaid-cli`), `export-confluence.ps1` automatically compiles every diagram to vector **SVG** (`dist\confluence\assets\*.svg`), embeds it in the `.docx`, and lets you drag/upload the `.svg` directly onto your Confluence Cloud page.

### Key Skills Included

* **`export-confluence`** (`/export-confluence`) — Exports `docs/*.md` into Confluence-ready Markdown (`dist/confluence/md/`), vector **SVG** diagrams (`dist/confluence/assets/*.svg`), and Word `.docx` (`dist/confluence/docx/`) with Git traceability banners for manual upload to client Confluence.
* **`setup-legacy-migration`** — Inspects a legacy Java repo, backs up `openspec/config.yaml`, installs the Java 25 legacy migration template, and fills in all `[PERSONALIZAR]` sections automatically.
* **`mutation-testing`** — Targeted **PIT (Pitest)** mutation analysis for Java 25 / JUnit 5 / AssertJ domain and application logic.
* **`sync-agent-symlinks`** — Keeps Antigravity, GitHub Copilot, Cursor, and Claude aligned on Windows 11 and Unix.
* **`enrich-us`**, **`using-git-worktrees`**, **`code-auditing`**, **`adversarial-review`**, **`commit`**, **`explain`**, **`factory`**, **`meta-prompt`**, **`openspec-sync-specs`**, **`playwright-qa-scenarios`**, **`playwright-skill`**, **`quick-change`**, **`show-spec-working`**, **`update-docs`**, **`writing-skills`**.

---

## 📄 License

Copyright (c) 2025 LIDR.co — Licensed under the MIT License.
