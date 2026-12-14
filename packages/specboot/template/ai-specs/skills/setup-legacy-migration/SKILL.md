---
name: setup-legacy-migration
description: Configure an existing legacy Java project for incremental migration to Java 25 LTS and Maven using OpenSpec. Copies docs/templates/openspec-config-legacy-java25.yaml to openspec/config.yaml, inspects pom.xml and project architecture, customizes all [PERSONALIZAR] sections, and sets precedence rules for Antigravity, GitHub Copilot, Cursor, and Claude.
author: LIDR.co (Modern Java 25 Edition)
version: 1.0.0
---

# setup-legacy-migration Skill

Prepare a legacy Java repository for a safe, incremental, zero-regression migration to **Java 25 LTS** and **Maven** without rewriting its architecture or touching its database schema.

## When to Use

- When onboarding a legacy Java application (e.g., Java 8/11/17, Spring Boot 2/3, Quartz, Oracle/JDBC, Struts, or custom Strategy pipelines) into `lidr-specboot2` + OpenSpec.
- When the user asks to "configure legacy migration", "set up `openspec/config.yaml` for migration", or "adapt specboot to our existing Java app".

## Workflow

### Step 1 — Verify Template & Backup Existing Config

1. Confirm `docs/templates/openspec-config-legacy-java25.yaml` exists in the repository.
2. Check whether `openspec/config.yaml` already exists:
   - If it exists, back it up to `openspec/config.yaml.bak` before making any changes.
   - Ensure the `openspec/` directory exists.
3. Copy `docs/templates/openspec-config-legacy-java25.yaml` to `openspec/config.yaml`.

### Step 2 — Inspect the Real Legacy Codebase

Before editing `openspec/config.yaml`, inspect the repository to replace every `[PERSONALIZAR]` placeholder with real facts:

1. **Build & Dependencies (`pom.xml`):**
   - Current Java version (`java.version`, `maven.compiler.source/target/release`).
   - Current Spring Boot / Spring Framework / Jakarta or `javax.*` version.
   - Database driver and persistence layer (Oracle, SQL Server, MySQL, PostgreSQL, JDBC Template, MyBatis, Hibernate/JPA, HikariCP).
   - Schedulers, messaging, or batch frameworks (Quartz, JMS, Kafka, etc.).
   - Bytecode-sensitive libraries (Lombok, Mockito, Byte Buddy, ASM, JaCoCo, MapStruct).
   - Prohibited legacy logging libraries (`log4j`, `log4j2`, `commons-logging`).
2. **Entry Points & Architecture (`src/main/java/`, `src/main/resources/`):**
   - Identify main entry points (controllers, schedulers, HTTP executors, XML configs).
   - Trace the primary architectural flow to preserve (e.g., `Quartz -> Controller -> Factory -> Service -> DAO -> DB`).
3. **Existing Tests & Verification:**
   - Detect JUnit 4 vs JUnit 5, Maven Wrapper presence (`mvnw.cmd` / `mvnw`), and existing JaCoCo configuration.

### Step 3 — Customize `openspec/config.yaml`

Update `openspec/config.yaml`:

1. Fill in **Stack objetivo** with the real target versions (Java 25 LTS, target Spring Boot 4.x version if applicable, real database engine, real scheduler/frameworks).
2. Fill in **Arquitectura que debe preservarse** with the actual package flow discovered in Step 2.
3. Remove `[PERSONALIZAR]` markers once replaced with verified project details.
4. Keep YAML strictly valid:
   - Only `schema`, `context`, and `rules` as top-level keys.
   - All context sections indented by 2 spaces under `context: |`.
   - Quote any list item in `rules:` that contains `: `.
   - No tab characters.

### Step 4 — Ensure Multi-Agent Precedence

Check `.github/copilot-instructions.md` (and `AGENTS.md` if customized locally). Ensure it explicitly states that for OpenSpec workflows and migration constraints, `openspec/config.yaml` takes precedence over generic greenfield rules in `docs/backend-standards.md` and `docs/base-standards.md`.

### Step 5 — Confirm & Report

Present a concise summary to the user:
- Backup created (if `openspec/config.yaml.bak` was generated).
- Detected source stack vs. target Java 25 stack.
- Architecture flow locked for preservation.
- Remaining manual decisions (if any, such as exact Spring Boot 4.x patch version or Postman collection path).

## Safety Rules

- **NEVER** overwrite `openspec/config.yaml` without creating `openspec/config.yaml.bak` first.
- **NEVER** invent architecture details or dependencies — read `pom.xml` and source files first.
- **NEVER** modify production Java code or `pom.xml` during this setup skill; its scope is strictly configuring OpenSpec and agent context.
