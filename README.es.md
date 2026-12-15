# Specboot: Desarrollo Guiado por Especificaciones (Edición Java 25 Moderno)

> 🌐 **English:** See [`README.md`](./README.md) for the English version.

Guía paso a paso para instalar y usar el flujo de **Spec-Driven Development (SDD)** con **OpenSpec** en proyectos **Java 25 LTS + Maven** (tanto proyectos nuevos *greenfield* como migraciones de aplicaciones *legacy*), optimizado para **Windows 11**, **Antigravity**, **GitHub Copilot**, **Cursor** y **Claude**.

---

## 📋 Prerrequisitos (Windows 11)

Antes de instalar Specboot en tu proyecto, verifica que cuentas con:

* **Java 25 LTS** (`java -version`)
* **Apache Maven** (`mvn -version`) — necesario una sola vez para generar el Maven Wrapper (`mvnw.cmd` / `mvnw`)
* **Node.js `20.19.0` o superior** (`node -v`) — requerido para OpenSpec y el instalador CLI de Specboot
* **Git** (`git --version`)
* **Docker Desktop** (o Podman) — requerido para tests de integración con **Testcontainers** (`verify`)
* **Pandoc** *(opcional)* — `winget install JohnMacFarlane.Pandoc`, necesario si vas a usar `/export-confluence` para exportar `.docx` a Confluence
* **mermaid-cli** *(opcional)* — `npm install -g @mermaid-js/mermaid-cli`, para pre-renderizar diagramas Mermaid a PNG con `-RenderMermaid`

---

## 🚀 Instalación Paso a Paso en un Proyecto Java

### Paso 1: Instalar e inicializar OpenSpec

Instala OpenSpec de forma global (una sola vez en el equipo):

```powershell
npm install -g @fission-ai/openspec@latest
```

Entra a la carpeta raíz de tu proyecto Java e inicializa OpenSpec:

```powershell
cd C:\ruta\a\tu-proyecto-java
openspec init
```

---

### Paso 2: Instalar Specboot en el proyecto

Desde la raíz de tu proyecto destino en PowerShell:

```powershell
# Proyecto nuevo (Greenfield Java 25 + Arquitectura Hexagonal)
node "C:\ruta\a\lidr-specboot2\packages\specboot\bin\init.js" .

# Migración de proyecto Java legacy (instala openspec/config.yaml para migración + precedencia)
node "C:\ruta\a\lidr-specboot2\packages\specboot\bin\init.js" . --legacy
```

Qué hace `init.js` automáticamente:
1. Copia `docs/`, `ai-specs/`, `.github/` y las plantillas sin sobrescribir archivos existentes.
2. Crea los enlaces de entrada (`AGENTS.md`, `CLAUDE.md`, `codex.md`, `GEMINI.md`).
3. Expone reglas, agentes y skills a **Antigravity** (`.agent/`), **GitHub Copilot** (`.github/agents/`, `.github/prompts/`), **Cursor** (`.cursor/`) y **Claude** (`.claude/`).
4. Con `--legacy`, respalda cualquier `openspec/config.yaml` existente en `openspec/config.yaml.bak`, instala la plantilla `docs/templates/openspec-config-legacy-java25.yaml` y agrega la regla de precedencia en `.github/copilot-instructions.md`.

---

### Paso 3: Sincronizar agentes y skills en Windows 11

Desbloquea los scripts PowerShell descargados y ejecuta el sincronizador:

```powershell
# 1. Desbloquear scripts descargados (elimina advertencia de firma de Windows)
Unblock-File -Path .\ai-specs\scripts\*.ps1

# 2. Sincronizar skills, reglas y agentes
# Carpeta local estándar (ej. C:\dev\mi-proyecto):
.\ai-specs\scripts\sync-agents.ps1

# Dentro de una carpeta sincronizada con OneDrive (recomendado para evitar conflictos con Junctions):
.\ai-specs\scripts\sync-agents.ps1 -CopyMode

# Opcional: aplicar también la configuración de migración legacy sobre un proyecto ya inicializado
.\ai-specs\scripts\sync-agents.ps1 -CopyMode -LegacyMigration
```

> **Política corporativa (`ExecutionPolicy`):** Si PowerShell bloquea la ejecución de scripts por directiva de empresa, ejecútalo con:
> ```powershell
> powershell -ExecutionPolicy Bypass -File .\ai-specs\scripts\sync-agents.ps1 -CopyMode
> ```

> **Recomendación para OneDrive:** Si usas `-CopyMode`, agrega `.agent/skills/`, `.claude/skills/` y `.cursor/skills/` a tu `.gitignore` para versionar solo los originales en `ai-specs/skills/`.

---

### Paso 4: Configurar Maven, Java 25 y el Maven Wrapper

1. **Proyectos nuevos (*Greenfield*):** Copia la plantilla base de Maven a la raíz:
   ```powershell
   Copy-Item ".\docs\templates\pom.xml" ".\pom.xml"
   ```
   * Ajusta `<groupId>`, `<artifactId>` y `<name>`.
   * **Spring Boot 4.2+ (Opcional):** El `pom.xml` base es Java 25 puro. Si el servicio requiere API REST, JPA o Flyway, descomenta los bloques de **Spring Boot 4.2+ y Spring Modulith** dentro del `pom.xml`.
2. **Proyectos *Legacy*:** Conserva tu `pom.xml` actual y pídele al agente en Antigravity o Copilot que ejecute el skill **`setup-legacy-migration`** para inspeccionar el repositorio y completar automáticamente las secciones `[PERSONALIZAR]` de `openspec/config.yaml`.
3. **Genera el Maven Wrapper:**
   ```powershell
   mvn wrapper:wrapper
   ```

---

### Paso 5: Verificar la instalación

Ejecuta el script de verificación de Maven desde la raíz del proyecto:

```powershell
# Validación rápida (Spotless + compilación Java 25 + tests unitarios/arquitectura)
.\ai-specs\scripts\code_review.ps1 -ApplyFormat -SkipAiReview

# Validación completa (incluye Testcontainers con verify)
.\ai-specs\scripts\code_review.ps1 -ApplyFormat -FullVerify
```

---

## 📄 Exportación Manual de Documentación a Confluence (`/export-confluence`)

La documentación técnica se mantiene siempre en `docs/` dentro de Git (**Docs-as-Code**). Cuando necesites subir los documentos manualmente al Confluence del cliente, invoca el skill **`/export-confluence`** desde **Antigravity**, **GitHub Copilot** o **Cursor**, o ejecuta el script directamente:

```powershell
# Exportación estándar: Markdown limpio (dist\confluence\md\) + Word .docx (dist\confluence\docx\)
.\ai-specs\scripts\export-confluence.ps1 -Version "1.0.0"

# Renderizando diagramas Mermaid a PNG embebidos en el .docx
.\ai-specs\scripts\export-confluence.ps1 -Version "1.0.0" -RenderMermaid

# Usando una plantilla Word corporativa del cliente
.\ai-specs\scripts\export-confluence.ps1 -Version "1.0.0" -ReferenceDoc ".\docs\templates\corporate-style.docx"
```

* **Confluence Cloud:** Copia y pega el contenido de `dist\confluence\md\<archivo>.md` (sin frontmatter YAML y con banner de trazabilidad Git).
* **Confluence Data Center / documentos extensos:** Usa **Import Word Document** en Confluence subiendo `dist\confluence\docx\<archivo>.docx`.

---

## 💡 Flujo Diario con OpenSpec

```bash
/enrich-us SCRUM-10        # Refina la historia de usuario
/ff SCRUM-10               # Genera specs, diseño y tasks.md
/apply SCRUM-10            # Implementa tarea por tarea con TDD
/verify SCRUM-10           # Valida implementación contra specs y Maven
/adversarial-review SCRUM-10  # Revisión independiente + mutation testing (Pitest)
/update-docs               # Actualiza docs/ y READMEs
/export-confluence         # Genera paquetes listos para subir manualmente a Confluence
/archive SCRUM-10          # Archiva el cambio completado
/commit                    # Commit enfocado y PR
```
