# Specboot: Augmented Spec-Driven Development (Modern Java 25 Edition)

![Specboot](https://drive.google.com/uc?export=view&id=1yic8hwSzSyQE6Zmf6__YNBcBvqiHMGEr)

Boot OpenSpec's Spec-Driven Development (SDD) workflow in any **Modern Java 25 + Maven** project and give consistent architectural superpowers to **Antigravity**, **GitHub Copilot**, **Cursor**, **Claude**, and **Gemini**.

This repository contains a portable set of development standards, Hexagonal Architecture rules, agent definitions, PowerShell/Bash automation scripts, and reusable AI skills designed to work seamlessly across multiple IDEs on **Windows 11** and **Unix/macOS**.

It is designed to work alongside [OpenSpec](https://github.com/Fission-AI/OpenSpec).

---

## 📁 Repository Structure

```text
.
├── .gitattributes                            # LF/CRLF rules for Windows 11, Spotless, and Maven Wrapper
├── .github/
│   ├── copilot-instructions.md               # Global GitHub Copilot entry point
│   ├── instructions/
│   │   └── java-backend.instructions.md      # Scoped Copilot rules (**/*.java, **/pom.xml)
│   └── agents/                               # Copilot custom agent definitions (synced)
├── .agent/                                   # Antigravity rules, workflows, and skills (synced)
├── .claude/                                  # Claude Code agents and skills (synced)
├── .cursor/                                  # Cursor agents and skills (synced)
├── docs/                                     # Single source of truth for technical standards
│   ├── base-standards.md                     # Core principles, TDD, English-only, multi-agent rules
│   ├── backend-standards.md                  # Java 25 LTS, Maven, conditional Spring Boot 4.2+, Hexagonal
│   ├── frontend-standards.md                 # Frontend standards (when applicable)
│   ├── documentation-standards.md            # Documentation structure and maintenance
│   ├── api-spec.yml                          # OpenAPI 3.1 contract specification
│   ├── data-model.md                         # Java 25 / PostgreSQL domain and data model
│   ├── development_guide.md                  # Local setup and workflow guide
│   └── templates/
│       └── pom.xml                           # Baseline Java 25 Maven POM (with opt-in Spring Boot 4.2+)
├── ai-specs/
│   ├── agents/                               # Canonical agent role definitions (backend-developer.md, etc.)
│   ├── scripts/
│   │   ├── sync-agents.ps1                   # Windows 11 multi-agent sync (Junctions / -CopyMode)
│   │   ├── code_review.ps1                   # Windows 11 Maven quality gate & AI review pipeline
│   │   └── code_review.sh                    # Unix/Git Bash review script
│   └── skills/                               # Canonical reusable skills (mutation-testing, sync-agent-symlinks, etc.)
├── packages/specboot/                        # CLI installer (`bin/init.js`) + mirrored `template/`
├── AGENTS.md                                 # Generic agent entry point -> docs/base-standards.md
├── CLAUDE.md                                 # Claude/Cursor entry point -> docs/base-standards.md
├── codex.md                                  # Codex/Copilot entry point -> docs/base-standards.md
└── GEMINI.md                                 # Gemini/Antigravity entry point -> docs/base-standards.md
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

---

### Step 1: Install and Initialize OpenSpec

Install OpenSpec globally (only needed once per machine):

```powershell
npm install -g @fission-ai/openspec@latest
```

Navigate to your target project root and initialize OpenSpec:

```powershell
cd C:\path	o\your-java-project
openspec init
```

---

### Step 2: Install Specboot into Your Project

Choose **one** of the following methods from your target project root:

#### Option A: Run the Specboot CLI Installer (Recommended)

If you have this `lidr-specboot2` repository cloned locally, run its `init.js` script pointing to your target project directory:

```powershell
# From your target project root (Windows 11 PowerShell)
node "C:\path	o\lidr-specboot2\packages\specbootin\init.js" .
```

*(If published to your npm registry, you can also run `npx @lidr/lidr-specboot`).*

What `init.js` does automatically:
1. Copies `docs/`, `ai-specs/`, `.github/`, and `pom.xml` template without overwriting existing files.
2. Creates links for `AGENTS.md`, `CLAUDE.md`, `codex.md`, and `GEMINI.md`.
3. Exposes agents and skills to **Antigravity** (`.agent/`), **GitHub Copilot** (`.github/agents/`), **Cursor** (`.cursor/`), and **Claude** (`.claude/`).
4. Uses **Directory Junctions** on Windows 11 (no admin rights required) with automatic copy fallback if Windows Developer Mode is disabled.

#### Option B: Manual Copy

Copy the contents of `packages/specboot/template/` and `.gitattributes` into your project root without overwriting your existing `README.md`.

---

### Step 3: Synchronize Agents & Skills (Windows 11)

On Windows 11, unblock the downloaded PowerShell scripts once and run the synchronizer:

```powershell
# 1. Unblock PowerShell scripts (removes Mark-of-the-Web warning)
Unblock-File -Path .i-specs\scripts\*.ps1

# 2. Synchronize skills, rules, and agents
# Standard local folder (e.g., C:\dev\my-project):
.i-specs\scripts\sync-agents.ps1

# Inside a OneDrive-synced folder (avoids OneDrive ReparsePoint/Junction conflicts):
.i-specs\scripts\sync-agents.ps1 -CopyMode
```

> **Corporate ExecutionPolicy note:** If PowerShell still blocks script execution due to an organizational policy, run it with `-ExecutionPolicy Bypass`:
> ```powershell
> powershell -ExecutionPolicy Bypass -File .i-specs\scripts\sync-agents.ps1 -CopyMode
> ```

> **OneDrive `.gitignore` tip:** When using `-CopyMode`, add `.agent/skills/`, `.claude/skills/`, and `.cursor/skills/` to your `.gitignore` so you only version the canonical copies under `ai-specs/skills/`.

---

### Step 4: Set Up Maven, Java 25, and the Maven Wrapper

1. **Create or update `pom.xml`:**
   If starting a new Java project, copy the baseline Java 25 POM to the project root (skip if `init.js` already created it):
   ```powershell
   Copy-Item ".\docs	emplates\pom.xml" ".\pom.xml"
   ```
   * Update `<groupId>`, `<artifactId>`, and `<name>` to match your project.
   * **Spring Boot 4.2+ (Optional):** The baseline `pom.xml` is pure Java 25 (zero Spring dependencies). If your project is a REST API, microservice, or JPA/Flyway service, uncomment the clearly marked **Spring Boot 4.2+ & Spring Modulith** blocks inside `pom.xml`.

2. **Generate the Maven Wrapper (`mvnw.cmd` and `mvnw`):**
   ```powershell
   mvn wrapper:wrapper
   ```
   From this point on, all developers and AI agents use `.\mvnw.cmd` (Windows PowerShell) or `./mvnw` (Git Bash/CI).

---

### Step 5: Customize `docs/` and Configure OpenSpec

1. **Customize `docs/`:**
   Update `docs/api-spec.yml`, `docs/data-model.md`, and `docs/development_guide.md` to reflect your real domain, endpoints, and database schema. Keep `docs/backend-standards.md` aligned with your team's Java 25 / Maven conventions.

2. **Update `openspec/config.yaml` (or `config.yml`):**
   Point OpenSpec to your Java 25 standards and agent definitions:

   ```yaml
   context: |
     Tech stack: Java 25 LTS, Maven (./mvnw / .\mvnw.cmd), conditional Spring Boot 4.2+ (Spring Framework 7 / Jakarta EE 11)
     Architecture: Hexagonal Architecture (Ports & Adapters) organized by Package by Feature, enforced with ArchUnit and Spring Modulith
     Persistence: PostgreSQL, Flyway migrations (ddl-auto=validate), MapStruct, FetchType.LAZY
     Testing: JUnit 5, AssertJ, Mockito, Testcontainers (@ServiceConnection, never H2), targeted Pitest mutation testing
     Code Quality: JSpecify static null-safety, Spotless formatting, strict compiler flags (-Xlint:all)
     All code, comments, documentation, scripts, and commit messages MUST be in English.

     Project specs (single source of truth):
     - docs/base-standards.md — core principles, TDD, English-only, multi-agent portability
     - docs/backend-standards.md — Java 25, Maven, Spring Boot 4.2+, Hexagonal Architecture, testing, security
     - docs/api-spec.yml — OpenAPI 3.1 contract specification
     - docs/data-model.md — domain and PostgreSQL data model
     - docs/documentation-standards.md — docs structure and maintenance
     For backend planning and reviews, adopt ai-specs/agents/backend-developer.md and save plans to .ai/plans/{feature_name}/backend.md.

   rules:
     _global:
       - Before creating any artifact, read and apply docs/base-standards.md
       - For backend-related artifacts, read docs/backend-standards.md and adopt ai-specs/agents/backend-developer.md
       - Use docs/api-spec.yml and docs/data-model.md for API and data consistency
       - Verify Java changes with .\mvnw.cmd spotless:apply test-compile, .\mvnw.cmd test, and .\mvnw.cmd verify
   ```

---

### Step 6: Verify the Installation

Run the Maven quality gate script from your project root:

```powershell
# Windows 11 (PowerShell)
.i-specs\scripts\code_review.ps1 -ApplyFormat -SkipAiReview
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

The recommended workflow in this repository uses official OpenSpec commands:

1. **`/enrich-us`** (optional): refine a vague user story or idea
2. **`/new`**: create a new OpenSpec change
3. **`/ff`**: generate all required OpenSpec artifacts (specs, design, `tasks.md`)
4. **`/apply`**: implement tasks one by one following TDD and `docs/backend-standards.md`
5. **`/verify`**: validate implementation against change artifacts and Maven gates
6. **`/adversarial-review`**: independent red-team review (includes targeted **Pitest** mutation analysis)
7. **`/archive`**: archive the completed change
8. **`/commit`**: create focused commit(s) and manage the Pull Request

![OpenSpec custom workflow reference](https://drive.google.com/uc?export=view&id=1Bu8hysVBlpBZgH3SVgRh3knHS7W4X5ud)

### Example: End-to-End Flow

```bash
/enrich-us SCRUM-10
/ff SCRUM-10
/apply SCRUM-10
/verify SCRUM-10
/adversarial-review SCRUM-10
/archive SCRUM-10
/commit
```

Before committing, run full verification (including Testcontainers integration tests):

```powershell
.i-specs\scripts\code_review.ps1 -ApplyFormat -FullVerify
```

### Key Skills Included

Skills live in `ai-specs/skills/` and are synced to `.agent/skills/`, `.claude/skills/`, and `.cursor/skills/`:

* **`mutation-testing`** — Targeted **PIT (Pitest)** mutation analysis for Java 25 / JUnit 5 / AssertJ domain and application logic (invoked automatically during `adversarial-review`).
* **`sync-agent-symlinks`** — Keeps Antigravity, GitHub Copilot, Cursor, and Claude aligned with `ai-specs/` and `docs/` on Windows 11 and Unix.
* **`enrich-us`** — Turns vague user stories or Jira tickets into implementation-ready specifications.
* **`using-git-worktrees`** — Creates isolated Git worktrees for parallel feature development.
* **`code-auditing`** — Systematic 6-phase audit covering security, performance, null-safety, architecture boundaries, and dead code.
* **`adversarial-review`**, **`commit`**, **`explain`**, **`factory`**, **`meta-prompt`**, **`openspec-sync-specs`**, **`playwright-qa-scenarios`**, **`playwright-skill`**, **`quick-change`**, **`show-spec-working`**, **`update-docs`**, **`writing-skills`**.

---

## 📖 Core Development Rules

All development follows `docs/base-standards.md` and `docs/backend-standards.md`:

1. **Java 25 LTS & Maven Only**: Use `record`, `sealed` hierarchies, pattern matching, Flexible Constructor Bodies, JSpecify (`@NullMarked` / `@Nullable`), and `./mvnw` / `.\mvnw.cmd`.
2. **Conditional Spring Boot 4.2+**: Add Spring Boot only when an application framework is genuinely required; keep pure domain libraries framework-free.
3. **Hexagonal Architecture (Package by Feature)**: Zero Spring, JPA, or Jackson imports inside `domain/`; verified automatically with **ArchUnit** and **Spring Modulith**.
4. **Contract-First & Clean Persistence**: OpenAPI 3.1 (`docs/api-spec.yml`), RFC 7807 `ProblemDetail`, Flyway migrations (`ddl-auto=validate`), MapStruct mappers, and `FetchType.LAZY`.
5. **Test-Driven Development (TDD)**: Fast unit tests (JUnit 5 + AssertJ + Mockito), real **Testcontainers** integration tests (never H2), and targeted Pitest mutation checks.
6. **English Only**: All code, comments, documentation, scripts, and commit messages in English.

---

## 🔧 Maintaining Standards

* **Single Source of Truth**: Always edit files in `docs/` and `ai-specs/` (never edit mirrored files in `.agent/`, `.claude/`, `.cursor/`, or `.github/agents/` directly).
* **Re-sync After Changes**: Run `.i-specs\scripts\sync-agents.ps1` (or with `-CopyMode` inside OneDrive) whenever you add, rename, or remove a skill or agent.
* **Keep `packages/specboot/template/` in Sync**: When updating shared standards or scripts in this template repo, mirror the changes into `packages/specboot/template/` so `init.js` scaffolds the latest version.

---

## 📄 License

Copyright (c) 2025 LIDR.co
Licensed under the MIT License

**English:**

The content of this repository is part of the AI4Devs program by LIDR.co. If you want to learn to code with AI like the pros and get more templates and resources like these, you can find all the information on the official website: [https://lidr.co/ia-devs](https://lidr.co/ia-devs)

**Español:**

El contenido de este repositorio es parte del programa AI4Devs de LIDR.co. Si quieres aprender a programar con IA como los pros, y obtener más plantillas y recursos como estos, puedes encontrar toda la información en la página oficial: [https://lidr.co/ia-devs](https://lidr.co/ia-devs)

---

## 🙏 Acknowledgements

Some workflows and skill patterns in this repository are inspired by the Superpowers framework ([obra/superpowers](https://github.com/obra/superpowers/tree/main)), especially `using-git-worktrees` and `writing-skills`, and `code-auditing` adapted from [jeffrigby/somepulp-agents](https://github.com/jeffrigby/somepulp-agents/tree/main).

**Made with 🤖 by the LIDR community**
