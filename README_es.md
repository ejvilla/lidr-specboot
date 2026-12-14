# Specboot: Desarrollo aumentado orientado por especificaciones (Java 25 moderno)

> 🌐 **English:** Consulta la guía original en [`README.md`](./README.md).

![Specboot](https://drive.google.com/uc?export=view&id=1yic8hwSzSyQE6Zmf6__YNBcBvqiHMGEr)

Inicia el flujo de Desarrollo Orientado por Especificaciones (SDD) de OpenSpec en cualquier proyecto de **Java 25 moderno + Maven** (greenfield o migración heredada) y proporciona capacidades arquitectónicas consistentes a **Antigravity**, **GitHub Copilot**, **Cursor**, **Claude** y **Gemini**.

Este repositorio contiene un conjunto portable de estándares de desarrollo, reglas de Arquitectura Hexagonal, plantillas para migraciones heredadas, definiciones de agentes, scripts de automatización para PowerShell/Bash y habilidades de IA reutilizables, diseñados para funcionar sin problemas en varios IDE en **Windows 11** y **Unix/macOS**.

Está diseñado para funcionar junto con [OpenSpec](https://github.com/Fission-AI/OpenSpec).

---

## 📁 Estructura del repositorio

```text
.
├── .gitattributes                                # Reglas LF/CRLF para Windows 11, Spotless y Maven Wrapper
├── .github/
│   ├── copilot-instructions.md                   # Punto de entrada global de GitHub Copilot
│   ├── instructions/
│   │   └── java-backend.instructions.md          # Reglas de Copilot con alcance (**/*.java, **/pom.xml)
│   └── agents/                                   # Definiciones de agentes personalizados de Copilot (sincronizadas)
├── .agent/                                       # Reglas, flujos de trabajo y habilidades de Antigravity (sincronizados)
├── .claude/                                      # Agentes y habilidades de Claude Code (sincronizados)
├── .cursor/                                      # Agentes y habilidades de Cursor (sincronizados)
├── docs/                                         # Fuente única de verdad para los estándares técnicos
│   ├── base-standards.md                         # Principios básicos, TDD, solo inglés y reglas multiagente
│   ├── backend-standards.md                      # Java 25 LTS, Maven, Spring Boot 4.2+ condicional y Hexagonal
│   ├── frontend-standards.md                     # Estándares de frontend (cuando corresponda)
│   ├── documentation-standards.md                # Estructura y mantenimiento de la documentación
│   ├── api-spec.yml                              # Especificación del contrato OpenAPI 3.1
│   ├── data-model.md                             # Modelo de dominio y datos Java 25 / PostgreSQL
│   ├── development_guide.md                      # Guía de configuración y flujo de trabajo local
│   └── templates/
│       ├── pom.xml                               # POM base de Java 25 (con Spring Boot 4.2+ opcional)
│       └── openspec-config-legacy-java25.yaml    # Plantilla de OpenSpec para migraciones de Java heredado a Java 25
├── ai-specs/
│   ├── agents/                                   # Definiciones canónicas de roles de agentes (backend-developer.md, etc.)
│   ├── scripts/
│   │   ├── sync-agents.ps1                       # Sincronización multiagente de Windows 11 (Junctions / -CopyMode / -LegacyMigration)
│   │   ├── code_review.ps1                       # Puerta de calidad de Maven y flujo de revisión con IA para Windows 11
│   │   └── code_review.sh                        # Script de revisión para Unix/Git Bash
│   └── skills/                                   # Habilidades canónicas reutilizables (mutation-testing, setup-legacy-migration, etc.)
├── packages/specboot/                            # Instalador CLI (`bin/init.js`) + `template/` reflejado
├── AGENTS.md                                     # Punto de entrada genérico para agentes -> docs/base-standards.md
├── CLAUDE.md                                     # Punto de entrada para Claude/Cursor -> docs/base-standards.md
├── codex.md                                      # Punto de entrada para Codex/Copilot -> docs/base-standards.md
└── GEMINI.md                                     # Punto de entrada para Gemini/Antigravity -> docs/base-standards.md
```

---

## 🤖 Compatibilidad multiagente (Windows 11 y Unix)

Todos los estándares se encuentran en `docs/` y `ai-specs/` como la **fuente única de verdad**, y se exponen automáticamente a cada IDE:

| Herramienta / IDE | Puntos de entrada y rutas reflejadas |
| :--- | :--- |
| **Antigravity** | `GEMINI.md`, `AGENTS.md`, `.agent/rules/`, `.agent/workflows/`, `.agent/skills/` |
| **GitHub Copilot** | `.github/copilot-instructions.md`, `.github/instructions/java-backend.instructions.md`, `.github/agents/` |
| **Cursor** | `CLAUDE.md`, `AGENTS.md`, `.cursor/agents/`, `.cursor/skills/` |
| **Claude Code** | `CLAUDE.md`, `.claude/agents/`, `.claude/skills/` |

---

## 🚀 Instalación paso a paso en un proyecto Java

### Requisitos previos

Antes de instalar Specboot en un proyecto de destino, verifica que tienes:

* **Java 25 LTS** (`java -version`)
* **Apache Maven** (`mvn -version`): necesario una vez para generar el Maven Wrapper (`mvnw.cmd` / `mvnw`)
* **Node.js `20.19.0` o superior** (`node -v`): necesario para OpenSpec y el instalador CLI de `specboot`
* **Git** (`git --version`)
* **Docker Desktop** (o Podman): necesario para las pruebas de integración con **Testcontainers** (`verify`)

---

### Paso 1: Instalar e inicializar OpenSpec

Instala OpenSpec globalmente (solo es necesario una vez por máquina):

```powershell
npm install -g @fission-ai/openspec@latest
```

Ve a la raíz del proyecto de destino e inicializa OpenSpec:

```powershell
cd C:\path\to\your-java-project
openspec init
```

---

### Paso 2: Instalar Specboot en tu proyecto

Ejecuta el instalador CLI de Specboot desde la raíz del proyecto de destino:

```powershell
# Proyecto Java 25 greenfield estándar (Windows 11 PowerShell)
node "C:\path\to\lidr-specboot2\packages\specboot\bin\init.js" .

# Migración de una aplicación Java heredada a Java 25 LTS (instala automáticamente openspec/config.yaml + reglas de precedencia)
node "C:\path\to\lidr-specboot2\packages\specboot\bin\init.js" . --legacy
```

*(Si se publica en tu registro npm, también puedes ejecutar `npx @lidr/lidr-specboot` o `npx @lidr/lidr-specboot --legacy`).*

Lo que `init.js` hace automáticamente:
1. Copia `docs/`, `ai-specs/`, `.github/` y las plantillas sin sobrescribir los archivos existentes.
2. Crea enlaces para `AGENTS.md`, `CLAUDE.md`, `codex.md` y `GEMINI.md`.
3. Expone agentes y habilidades a **Antigravity** (`.agent/`), **GitHub Copilot** (`.github/agents/`), **Cursor** (`.cursor/`) y **Claude** (`.claude/`).
4. Usa **Directory Junctions** en Windows 11 (sin requerir derechos de administrador), con una copia alternativa automática si el Modo de desarrollador de Windows está desactivado.
5. Con `--legacy`, crea una copia de seguridad de cualquier `openspec/config.yaml` existente en `openspec/config.yaml.bak`, instala `docs/templates/openspec-config-legacy-java25.yaml` como `openspec/config.yaml` y añade la cláusula de precedencia heredada a `.github/copilot-instructions.md`.

---

### Paso 3: Sincronizar agentes y habilidades (Windows 11)

En Windows 11, desbloquea una vez los scripts de PowerShell descargados y ejecuta el sincronizador:

```powershell
# 1. Desbloquear scripts de PowerShell (elimina la advertencia Mark-of-the-Web)
Unblock-File -Path .\ai-specs\scripts\*.ps1

# 2. Sincronizar habilidades, reglas y agentes
# Carpeta local estándar (por ejemplo, C:\dev\my-project):
.\ai-specs\scripts\sync-agents.ps1

# Dentro de una carpeta sincronizada con OneDrive (evita conflictos de ReparsePoint/Junction de OneDrive):
.\ai-specs\scripts\sync-agents.ps1 -CopyMode

# Opcional: aplicar también la configuración de OpenSpec para migraciones heredadas después de la instalación
.\ai-specs\scripts\sync-agents.ps1 -CopyMode -LegacyMigration
```

> Nota sobre `ExecutionPolicy` corporativa: si PowerShell todavía bloquea la ejecución de scripts debido a una política organizativa, ejecútalo con `-ExecutionPolicy Bypass`:
> ```powershell
> powershell -ExecutionPolicy Bypass -File .\ai-specs\scripts\sync-agents.ps1 -CopyMode
> ```

> Consejo sobre `.gitignore` y OneDrive: al usar `-CopyMode`, añade `.agent/skills/`, `.claude/skills/` y `.cursor/skills/` a tu `.gitignore` para versionar únicamente las copias canónicas bajo `ai-specs/skills/`.

---

### Paso 4: Configurar Maven, Java 25 y el Maven Wrapper

1. **Proyectos greenfield: crear o actualizar `pom.xml`:**
   ```powershell
   Copy-Item ".\docs\templates\pom.xml" ".\pom.xml"
   ```
   * Actualiza `<groupId>`, `<artifactId>` y `<name>` para que coincidan con tu proyecto.
   * **Spring Boot 4.2+ (opcional):** el `pom.xml` base es Java 25 puro (sin dependencias de Spring). Descomenta los bloques de **Spring Boot 4.2+ y Spring Modulith** dentro de `pom.xml` solo cuando desarrolles una API REST, un microservicio o un servicio con JPA/Flyway.
2. **Proyectos de migración heredada:** conserva tu `pom.xml` actual y pide a tu agente de código que ejecute la habilidad **`setup-legacy-migration`** para que inspeccione tu `pom.xml` real y personalice las secciones `[PERSONALIZAR]` de `openspec/config.yaml`.
3. **Generar el Maven Wrapper (`mvnw.cmd` y `mvnw`):**
   ```powershell
   mvn wrapper:wrapper
   ```

---

### Paso 5: Verificar la instalación

Ejecuta el script de puerta de calidad de Maven desde la raíz del proyecto:

```powershell
# Windows 11 (PowerShell)
.\ai-specs\scripts\code_review.ps1 -ApplyFormat -SkipAiReview
```

```bash
# Git Bash / Linux / macOS / CI
./mvnw spotless:apply test-compile
./mvnw test
```

**Señales de verificación esperadas:**
* Maven compila correctamente con Java 25 (`<release>25</release>`) y Spotless pasa.
* Al abrir el proyecto en **Antigravity**, se cargan `.agent/rules/backend-standards.md` y `.agent/skills/`.
* Al abrir cualquier archivo `.java` o `pom.xml` en **GitHub Copilot**, se aplica automáticamente `.github/instructions/java-backend.instructions.md`.
* `.gitattributes` conserva `LF` para Java/Markdown/`mvnw` y `CRLF` para archivos `.cmd`/`.ps1`.

---

## 💡 Uso: flujo de trabajo oficial de OpenSpec

1. **`/enrich-us`** (opcional): perfeccionar una historia de usuario o idea vaga
2. **`/new`**: crear un cambio de OpenSpec
3. **`/ff`**: generar todos los artefactos requeridos de OpenSpec (especificaciones, diseño y `tasks.md`)
4. **`/apply`**: implementar las tareas una por una siguiendo TDD y los estándares
5. **`/verify`**: validar la implementación frente a los artefactos del cambio y las puertas de Maven
6. **`/adversarial-review`**: revisión independiente de equipo rojo (incluye análisis de mutaciones específico con **Pitest**)
7. **`/archive`**: archivar el cambio completado
8. **`/commit`**: crear commits enfocados y gestionar el Pull Request

### Habilidades incluidas

* **`setup-legacy-migration`**: inspecciona un repositorio Java heredado, realiza una copia de seguridad de `openspec/config.yaml`, instala la plantilla de migración heredada a Java 25 y completa automáticamente todas las secciones `[PERSONALIZAR]`.
* **`mutation-testing`**: análisis de mutaciones específico con **PIT (Pitest)** para lógica de dominio y aplicación en Java 25 / JUnit 5 / AssertJ.
* **`sync-agent-symlinks`**: mantiene alineados Antigravity, GitHub Copilot, Cursor y Claude en Windows 11 y Unix.
* **`enrich-us`**, **`using-git-worktrees`**, **`code-auditing`**, **`adversarial-review`**, **`commit`**, **`explain`**, **`factory`**, **`meta-prompt`**, **`openspec-sync-specs`**, **`playwright-qa-scenarios`**, **`playwright-skill`**, **`quick-change`**, **`show-spec-working`**, **`update-docs`**, **`writing-skills`**.

---

## 📄 Licencia

Copyright (c) 2025 LIDR.co — Licenciado bajo la Licencia MIT.
