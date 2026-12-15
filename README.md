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
│   │   ├── export-confluence.ps1                 # Windows 11 Confluence manual export (cleaned MD + Pandoc DOCX)
│   │   └── code_review.sh                        # Unix/Git Bash review script
│   └── skills/                                   # Canonical reusable skills (mutation-testing, setup-legacy-migration, export-confluence, etc.)
├── packages/specboot/                            # CLI installer (`bin/init.js`) + mirrored `template/`
├── AGENTS.md                                     # Generic agent entry point -> docs/base-standards.md
├── CLAUDE.md                                     # Claude/Cursor entry point -> docs/base-standards.md
├── codex.md                                      # Codex/Copilot entry point -> docs/base-standards.md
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
* **mermaid-cli** *(optional)* — `npm install -g @mermaid-js/mermaid-cli`, used with `-RenderMermaid` to embed Mermaid diagrams as PNGs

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

## 💡 Usage: Official OpenSpec Workflow

1. **`/enrich-us`** (optional): refine a vague user story or idea
2. **`/new`**: create a new OpenSpec change
3. **`/ff`**: generate all required OpenSpec artifacts (specs, design, `tasks.md`)
4. **`/apply`**: implement tasks one by one following TDD and standards
5. **`/verify`**: validate implementation against change artifacts and Maven gates
6. **`/adversarial-review`**: independent red-team review (includes targeted **Pitest** mutation analysis)
7. **`/archive`**: archive the completed change
8. **`/commit`**: create focused commit(s) and manage the Pull Request

### Key Skills Included

* **`export-confluence`** (`/export-confluence`) — Exports `docs/*.md` into Confluence-ready Markdown (`dist/confluence/md/`) and Word `.docx` (`dist/confluence/docx/`) with Git traceability banners and optional Mermaid PNG rendering for manual upload to client Confluence.
* **`setup-legacy-migration`** — Inspects a legacy Java repo, backs up `openspec/config.yaml`, installs the Java 25 legacy migration template, and fills in all `[PERSONALIZAR]` sections automatically.
* **`mutation-testing`** — Targeted **PIT (Pitest)** mutation analysis for Java 25 / JUnit 5 / AssertJ domain and application logic.
* **`sync-agent-symlinks`** — Keeps Antigravity, GitHub Copilot, Cursor, and Claude aligned on Windows 11 and Unix.
* **`enrich-us`**, **`using-git-worktrees`**, **`code-auditing`**, **`adversarial-review`**, **`commit`**, **`explain`**, **`factory`**, **`meta-prompt`**, **`openspec-sync-specs`**, **`playwright-qa-scenarios`**, **`playwright-skill`**, **`quick-change`**, **`show-spec-working`**, **`update-docs`**, **`writing-skills`**.

---

## 📄 License

Copyright (c) 2025 LIDR.co — Licensed under the MIT License.
