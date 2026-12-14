# Guía de Instalación y Uso — Specboot (Java 25 Moderno)

Esta guía explica paso a paso cómo instalar, configurar y utilizar **Specboot** junto con **OpenSpec** en cualquier proyecto **Java 25 LTS + Maven** (con soporte opcional para **Spring Boot 4.2+**), optimizado para trabajar en **Windows 11** con **Antigravity**, **GitHub Copilot**, **Cursor** y **Claude**.

---

## 1. Prerrequisitos

Antes de comenzar, verifica que tienes instalado en tu equipo:

* **Java 25 LTS** (`java -version`)
* **Apache Maven** (`mvn -version`) — necesario una sola vez para generar el Maven Wrapper (`mvnw.cmd` / `mvnw`)
* **Node.js `20.19.0` o superior** (`node -v`) — requerido por OpenSpec y el instalador `specboot`
* **Git** (`git --version`)
* **Docker Desktop** (o Podman) — necesario para ejecutar tests de integración con **Testcontainers** (`verify`)

---

## 2. Instalar e inicializar OpenSpec

Si aún no tienes OpenSpec instalado de forma global en tu equipo:

```powershell
npm install -g @fission-ai/openspec@latest
```

Luego, ve a la raíz de tu proyecto Java destino e inicializa OpenSpec:

```powershell
cd C:\ruta\a\tu-proyecto-java
openspec init
```

---

## 3. Instalar Specboot en tu proyecto

Desde la raíz de tu proyecto Java destino, elige **una** de estas dos opciones:

### Opción A: Usar el instalador CLI de Specboot (Recomendada)

Si tienes clonado el repositorio `lidr-specboot2` en tu máquina, ejecuta su instalador apuntando a la carpeta actual (`.`):

```powershell
node "C:\ruta\a\lidr-specboot2\packages\specboot\bin\init.js" .
```

El instalador se encarga automáticamente de:
1. Copiar `docs/`, `ai-specs/`, `.github/` y la plantilla `pom.xml` sin sobrescribir archivos existentes.
2. Enlazar `AGENTS.md`, `CLAUDE.md`, `codex.md` y `GEMINI.md`.
3. Exponer reglas, agentes y skills hacia **Antigravity** (`.agent/`), **GitHub Copilot** (`.github/agents/`), **Cursor** (`.cursor/`) y **Claude** (`.claude/`).

### Opción B: Copia manual

Copia el contenido de `packages/specboot/template/` y el archivo `.gitattributes` hacia la raíz de tu proyecto (sin sobrescribir tu `README.md` existente).

---

## 4. Sincronizar agentes y skills en Windows 11

En Windows 11, los scripts descargados de internet suelen estar bloqueados por seguridad (*Mark of the Web*). Desbloquéalos una sola vez y ejecuta el sincronizador:

```powershell
# 1. Desbloquear los scripts de PowerShell
Unblock-File -Path .\ai-specs\scripts\*.ps1

# 2. Sincronizar skills, reglas y agentes:
# Si tu proyecto está en una carpeta local normal (ej. C:\dev\mi-proyecto):
.\ai-specs\scripts\sync-agents.ps1

# Si tu proyecto está dentro de OneDrive (evita conflictos de Junctions/ReparsePoints):
.\ai-specs\scripts\sync-agents.ps1 -CopyMode
```

> **Nota sobre políticas corporativas (ExecutionPolicy):** Si PowerShell bloquea la ejecución por firma digital, lánzalo así:
> ```powershell
> powershell -ExecutionPolicy Bypass -File .\ai-specs\scripts\sync-agents.ps1 -CopyMode
> ```

> **Consejo para `.gitignore` en OneDrive:** Si utilizas `-CopyMode`, agrega `.agent/skills/`, `.claude/skills/` y `.cursor/skills/` a tu `.gitignore` para versionar únicamente la fuente de verdad en `ai-specs/skills/`.

---

## 5. Configurar Maven, Java 25 y el Maven Wrapper

1. **Copia el `pom.xml` base** (si es un proyecto nuevo y aún no tienes uno):
   ```powershell
   Copy-Item ".\docs\templates\pom.xml" ".\pom.xml"
   ```
   * Ajusta `<groupId>`, `<artifactId>` y `<name>` a los datos de tu proyecto.
   * **Spring Boot 4.2+ (Opcional):** El `pom.xml` base es Java 25 puro (sin dependencias de Spring). Si tu proyecto es una API REST, microservicio o usa JPA/Flyway, descomenta los bloques de **Spring Boot 4.2+ y Spring Modulith** dentro del `pom.xml`.

2. **Genera el Maven Wrapper (`mvnw.cmd` y `mvnw`):**
   ```powershell
   mvn wrapper:wrapper
   ```
   A partir de este momento, tanto desarrolladores como agentes de IA deben usar siempre `.\mvnw.cmd` (PowerShell) o `./mvnw` (Git Bash / CI).

---

## 6. Configurar `openspec/config.yaml`

Abre `openspec/config.yaml` (o `config.yml`) en tu proyecto y configura el contexto de Java 25 para que todos los comandos de OpenSpec respeten tus estándares:

```yaml
context: |
  Tech stack: Java 25 LTS, Maven (./mvnw / .\mvnw.cmd), conditional Spring Boot 4.2+ (Spring Framework 7 / Jakarta EE 11)
  Architecture: Hexagonal Architecture (Ports & Adapters) organized by Package by Feature, enforced with ArchUnit and Spring Modulith
  Persistence: PostgreSQL, Flyway migrations (ddl-auto=validate), MapStruct, FetchType.LAZY
  Testing: JUnit 5, AssertJ, Mockito, Testcontainers (@ServiceConnection, never H2), targeted Pitest mutation testing
  Code Quality: JSpecify static null-safety, Spotless formatting, strict compiler flags (-Xlint:all)
  All code, comments, documentation, scripts, and commit messages MUST be in English.

  Project specs (single source of truth):
  - docs/base-standards.md
  - docs/backend-standards.md
  - docs/api-spec.yml
  - docs/data-model.md
  - docs/documentation-standards.md
  For backend planning and reviews, adopt ai-specs/agents/backend-developer.md and save plans to .ai/plans/{feature_name}/backend.md.

rules:
  _global:
    - Before creating any artifact, read and apply docs/base-standards.md
    - For backend-related artifacts, read docs/backend-standards.md and adopt ai-specs/agents/backend-developer.md
    - Verify Java changes with .\mvnw.cmd spotless:apply test-compile, .\mvnw.cmd test, and .\mvnw.cmd verify
```

---

## 7. Verificar la instalación

Ejecuta el pipeline de validación en PowerShell desde la raíz del proyecto:

```powershell
# Formateo con Spotless + compilación Java 25 + tests unitarios y de arquitectura
.\ai-specs\scripts\code_review.ps1 -ApplyFormat -SkipAiReview
```

Para incluir también los tests de integración con **Testcontainers** (requiere Docker activo):

```powershell
.\ai-specs\scripts\code_review.ps1 -ApplyFormat -FullVerify
```

### Checklist de confirmación
* `.\mvnw.cmd` compila sin errores bajo Java 25 y Spotless aplica el formato correctamente.
* En **Antigravity**, el proyecto carga `.agent/rules/backend-standards.md` y `.agent/skills/`.
* En **GitHub Copilot**, al abrir cualquier `.java` o `pom.xml`, se aplican automáticamente las reglas de `.github/instructions/java-backend.instructions.md`.

---

## 8. Flujo de trabajo diario con OpenSpec

Para desarrollar cualquier nueva funcionalidad de principio a fin:

1. `/enrich-us` *(opcional)*: refina una historia de usuario o ticket ambiguo.
2. `/ff`: genera las especificaciones, diseño y lista de tareas (`tasks.md`).
3. **Planificación backend:** pide al agente `backend-developer` que genere el plan técnico en `.ai/plans/{feature_name}/backend.md`.
4. `/apply`: implementa las tareas siguiendo TDD y `docs/backend-standards.md`.
5. `/verify`: valida la implementación contra las especificaciones y ejecuta Maven.
6. `/adversarial-review`: revisión crítica independiente (incluye análisis de mutación dirigido con **Pitest**).
7. `/archive` y `/commit`: archiva el cambio y prepara el commit / Pull Request.

---

## 9. Mantenimiento

* **Fuente única de verdad:** Edita siempre los archivos en `docs/` y `ai-specs/`. Nunca edites directamente las copias en `.agent/`, `.claude/`, `.cursor/` o `.github/agents/`.
* **Resincronizar:** Cada vez que agregues o modifiques un skill o agente, vuelve a correr `.\ai-specs\scripts\sync-agents.ps1` (o con `-CopyMode` en OneDrive).