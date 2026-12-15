# Guía Operativa de Desarrollo Guiado por Especificaciones (SDD) — Java 25 LTS y OpenSpec

> **Propósito:** Este documento constituye la guía práctica y *runbook* de referencia para que cualquier programador o agente de IA (**Antigravity**, **GitHub Copilot**, **Cursor**, **Claude** o **Codex**) inicialice proyectos y ejecute de punta a punta el ciclo de vida de **Spec-Driven Development (SDD)** con **OpenSpec** sobre **Java 25 LTS + Maven**, tanto en desarrollos nuevos (*Greenfield*) como en migraciones incrementales de aplicaciones *Legacy*.

---

## 1. Arquitectura de Gobierno y Fuente Única de Verdad

El repositorio separa estrictamente las **reglas canónicas** de los **espejos específicos de cada IDE**:

| Ubicación | Rol en el flujo SDD |
| :--- | :--- |
| `docs/base-standards.md` | Reglas transversales: desarrollo incremental, TDD, trazabilidad, disciplina de commits atómicos por tarea y reglas de actualización de artefactos. |
| `docs/backend-standards.md` | Estándares técnicos para proyectos nuevos: **Java 25 LTS**, **Maven Wrapper**, **Spring Boot 4.2+** (condicional), **Arquitectura Hexagonal**, JUnit 5, AssertJ, Mockito, Testcontainers y ArchUnit. |
| `docs/documentation-standards.md` | Reglas de documentación como código (**Docs-as-Code**), formatos compatibles con Confluence y exportación manual. |
| `docs/openspec-tasks-mandatory-steps.md` | Lista de verificación obligatoria para estructurar y ejecutar `tasks.md` durante `/ff` y `/apply`. |
| `openspec/config.yaml` | Configuración activa de OpenSpec. En **migraciones legacy**, este archivo tiene **precedencia** sobre `docs/backend-standards.md` para preservar la arquitectura, el motor de base de datos existente y el idioma español (`es-419`). |
| `ai-specs/skills/` y `ai-specs/agents/` | Definiciones canónicas de roles y *skills* reutilizables (`/enrich-us`, `/setup-legacy-migration`, `/mutation-testing`, `/update-docs`, `/export-confluence`, etc.). |
| `.agent/`, `.github/`, `.cursor/`, `.claude/` | Espejos sincronizados automáticamente para que todos los asistentes compartan exactamente las mismas reglas y comandos. |

---

## 2. Prerrequisitos del Entorno de Desarrollo

Antes de iniciar un proyecto, verifica que el equipo del programador disponga de:

* **Java 25 LTS** (`java -version`)
* **Apache Maven** (`mvn -version`) — necesario una sola vez para generar el Maven Wrapper (`mvnw.cmd` / `mvnw`)
* **Node.js `20.19.0` o superior** (`node -v`) — requerido por OpenSpec, el instalador CLI y `mermaid-cli`
* **OpenSpec CLI** instalado globalmente:
  ```powershell
  npm install -g @fission-ai/openspec@latest
  ```
* **Git** (`git --version`)
* **Docker Desktop** (o Podman) — requerido para pruebas de integración con **Testcontainers** (`verify`)
* **Pandoc** *(opcional, recomendado para Confluence)* — `winget install JohnMacFarlane.Pandoc` (genera `.docx` desde Markdown)
* **mermaid-cli** *(opcional, recomendado para diagramas SVG)* — `npm install -g @mermaid-js/mermaid-cli` (el inicializador puede instalarlo automáticamente)

---

## 3. Fase 0: Inicialización de un Proyecto Nuevo o Legacy

Desde la carpeta raíz de tu proyecto Java destino, invoca por ruta el inicializador interactivo ubicado en la raíz del repositorio de plantillas (`specboot`):

### En Windows 11 (PowerShell)
```powershell
# 1. Desbloqueo único del script en la carpeta de plantillas
Unblock-File -Path "C:\ruta\a\specboot\init-project.ps1"

# 2. Ubicarse en el proyecto a trabajar e iniciar el menú interactivo
cd C:\ruta\a\tu-proyecto-java
& "C:\ruta\a\specboot\init-project.ps1"

# Alternativa con bypass si aplica política corporativa de ejecución:
powershell -ExecutionPolicy Bypass -File "C:\ruta\a\specboot\init-project.ps1" -TargetPath "C:\ruta\a\tu-proyecto-java"
```

### En Git Bash / WSL / Linux / macOS
```bash
chmod +x /ruta/a/specboot/init-project.sh
cd /ruta/a/tu-proyecto-java
/ruta/a/specboot/init-project.sh
```

### Qué configurar en el menú interactivo

1. **Selecciona un Preset rápido:**
   * **`[G]` Greenfield Java 25:** Instala la estructura estándar, copia `docs/templates/pom.xml` si no existe `pom.xml`, genera el Maven Wrapper y aplica Arquitectura Hexagonal.
   * **`[L]` Legacy Java Migration:** Ejecuta el instalador con `--legacy`, respalda cualquier `openspec/config.yaml` previo en `openspec/config.yaml.bak`, instala la plantilla de migración Java 25, agrega la regla de precedencia en `.github/copilot-instructions.md` y conserva intacto el `pom.xml` existente.
2. **Verifica las opciones clave del menú:**
   * **`[4] Agent Sync Mode`:** Si el proyecto vive dentro de **OneDrive**, el script activa automáticamente **`CopyMode`** (`-CopyMode`) para evitar conflictos con *Junctions* de Windows.
   * **`[7] Update .gitignore`:** Agrega `dist/` (artefactos exportados a Confluence) y, en `CopyMode`, las carpetas espejo `.agent/skills/`, `.claude/skills/` y `.cursor/skills/`.
   * **`[9] Install mermaid-cli`:** Instala `@mermaid-js/mermaid-cli` (`mmdc`) si aún no está en el equipo para compilar diagramas Mermaid a **SVG** vectorial.
3. **Paso adicional obligatorio solo en proyectos *Legacy*:**
   Abre el proyecto en **Antigravity** o **GitHub Copilot** y ejecuta el *skill* **`setup-legacy-migration`**:
   > *"Usa el skill `setup-legacy-migration` para inspeccionar este repositorio y completar `openspec/config.yaml`."*
   El agente leerá `pom.xml`, detectará la versión origen de Java/Spring, el motor de base de datos, planificadores (ej. Quartz) y el flujo de paquetes a preservar, reemplazando todos los bloques `[PERSONALIZAR]` sin modificar código productivo.

---

## 4. Cómo Debe Trabajar el Programador: Ciclo de Vida Completo

Cada requerimiento, historia de usuario o incremento de migración debe ejecutarse siguiendo estas **8 etapas secuenciales**. El programador actúa como **arquitecto, revisor de diffs cortos y aprobador de cada etapa**, mientras el agente ejecuta las tareas siguiendo las reglas del repositorio.

```text
  [1. /enrich-us] ──▶ [2. /new + /ff] ──▶ [3. /apply (1 tarea = 1 commit)]
                                                        │
  [8. /archive + /commit] ◀── [7. /export-confluence] ◀── [6. /update-docs] ◀── [5. /adversarial-review] ◀── [4. /verify]
```

### Etapa 1 — Refinamiento del Requerimiento (`/enrich-us`, opcional)
* **Cuándo usarla:** Cuando la historia de usuario o ticket es ambiguo, incompleto o carece de criterios de aceptación verificables.
* **Qué hace el programador:** Invoca `/enrich-us <texto-o-id-ticket>`.
* **Resultado esperado:** El agente estructura el problema, las reglas de negocio, casos borde, impacto técnico y criterios de aceptación listos para especificar.

### Etapa 2 — Aislamiento en Rama, Propuesta y Diseño (`/new` $\rightarrow$ `/ff`)
* **Regla de aislamiento:** Antes de tocar código, el programador crea una rama dedicada (nunca se trabaja directo sobre `main` o `develop`):
  ```bash
  git checkout -b feat/<change-id>
  ```
  *(Opcionalmente, usar el skill `using-git-worktrees` para trabajar en paralelo sin mezclar cambios locales).*
* **Qué hace el programador:**
  1. Crea el cambio con `/new <change-id>` (por ejemplo, `/new SCRUM-104-calculo-comision`).
  2. Genera todos los artefactos de planificación con `/ff <change-id>` (*Fast-Forward*).
* **Artefactos que genera el agente en `openspec/changes/<change-id>/`:**
  * `proposal.md`: Alcance, motivación, análisis de riesgos y criterios de aceptación.
  * `design.md`: Decisiones técnicas, clases/paquetes afectados y contratos (OpenAPI / DTOs / persistencia).
  * `specs/`: Escenarios verificables (*Given / When / Then*).
  * `tasks.md`: Lista ordenada de tareas diseñadas como **incrementos verticales (*Vertical Slices*)** compilables y testeables, cada una con su comando de verificación Maven.
* **Acción de control del programador:** Revisar `design.md` y `tasks.md` **antes** de pasar a `/apply`. Si una tarea en `tasks.md` es demasiado grande (abarca múltiples capas o muchos archivos), pedir al agente que la divida en subtareas atómicas.

### Etapa 3 — Implementación Incremental con Micro-Commits (`/apply`)
* **Objetivo:** Evitar entregas masivas de decenas de archivos sin revisar. El programador debe poder auditar **cambios cortos, compilables y reversibles** a medida que avanza el desarrollo.
* **Qué hace el programador:** Invoca `/apply <change-id>`.
* **Bucle obligatorio que ejecuta el agente por CADA tarea de `tasks.md`:**
  1. **TDD (Rojo $\rightarrow$ Verde $\rightarrow$ Refactor):** Escribe primero el test unitario que falla (JUnit 5 + AssertJ + Mockito), implementa el código mínimo limpio y refactoriza aplicando modismos de **Java 25** (`record`, `sealed` + `switch` exhaustivo, cuerpos de constructor flexibles, JSpecify).
  2. **Compuerta Verde (Green-Commit Gate):** Ejecuta el Maven Wrapper antes de cerrar la tarea:
     ```powershell
     .\mvnw.cmd spotless:apply test-compile test
     ```
     *(En migraciones legacy con regla de cobertura, verifica además `.\mvnw.cmd test jacoco:report` para asegurar cobertura $\ge 90\%$ por paquete).*
  3. **Registro en `tasks.md` y Commit Atómico:** Una vez que compilación y pruebas pasan en verde:
     * Marca la tarea como completada `- [x] <id> <descripción>` en `openspec/changes/<change-id>/tasks.md`.
     * Hace `git add` **únicamente** de los archivos de esa tarea y `tasks.md`.
     * Crea un commit siguiendo *Conventional Commits* con trazabilidad OpenSpec:
       ```text
       feat(SCRUM-104): implement commission calculation rule

       OpenSpec-Change: SCRUM-104
       OpenSpec-Task: 1.2
       ```
     * Anota el hash corto del commit al final de la línea en `tasks.md` (ej.: `- [x] 1.2 Implementar cálculo de comisión (`a1b2c3d`)`).
* **Cómo audita el programador durante esta fase:**
  * Puede revisar cada tarea en su IDE (`GitLens`, `Git Graph` o `git show a1b2c3d`) con diffs de 20 a 80 líneas.
  * Si una tarea introduce un problema, puede revertir únicamente ese incremento (`git revert a1b2c3d`) sin perder el resto del avance.
  * **Si surge un ajuste durante `/apply`:** No pedir "arregla esto rápido" fuera de proceso. Actualizar primero la spec/diseño/tarea afectada en `openspec/changes/<change-id>/` y luego implementar.

### Etapa 4 — Verificación Integral y Compuerta de Calidad (`/verify` + `code_review.ps1`)
* **Qué hace el programador:** Invoca `/verify <change-id>` y ejecuta la compuerta de calidad completa del repositorio:
  ```powershell
  powershell -ExecutionPolicy Bypass -File .\ai-specs\scripts\code_review.ps1 -ApplyFormat -FullVerify
  ```
* **Qué se valida:**
  * Cumplimiento 100% de todos los escenarios definidos en `specs/` y tareas en `tasks.md`.
  * Formateo automático con **Spotless**, compilación limpia en Java 25, pruebas unitarias, pruebas de arquitectura (**ArchUnit**) y pruebas de integración (**Testcontainers** o suite de regresión en legacy).
  * En proyectos legacy, cumplimiento del umbral de cobertura **JaCoCo $\ge 90\%$**.

### Etapa 5 — Revisión Independiente y Mutation Testing (`/adversarial-review`)
* **Qué hace el programador:** Invoca `/adversarial-review <change-id>`.
* **Qué ejecuta el agente:**
  * Auditoría crítica (*red-team*) buscando fugas de arquitectura, condiciones de carrera, manejo inseguro de nulos, vulnerabilidades o regresiones silenciosas.
  * Ejecución dirigida de **Pitest** (`mutation-testing`) sobre las clases de dominio y aplicación modificadas para comprobar que los tests detectan mutaciones reales en la lógica y no son pruebas superficiales.
* **Regla de trazabilidad:** Cualquier corrección o test adicional generado en las Etapas 4 o 5 se registra en su **propio commit separado** (ej. `test(SCRUM-104): kill pitest mutants in commission calculator`) para distinguir la implementación original del endurecimiento posterior.

### Etapa 6 — Actualización de Documentación Técnica (`/update-docs`)
* **Qué hace el programador:** Invoca `/update-docs` antes de cerrar el cambio.
* **Qué actualiza el agente:**
  * `docs/data-model.md` (si hubo cambios de dominio o persistencia, manteniendo diagramas en bloques ```` ```mermaid ````).
  * `docs/api-spec.yml` (si se crearon o modificaron contratos REST).
  * `docs/backend-standards.md`, `README.md` y manuales operativos si cambiaron flujos, comandos o configuración.
  * Toda la documentación se redacta en Markdown estándar (GFM) compatible con Confluence.

### Etapa 7 — Exportación Manual a Confluence Cloud (`/export-confluence`)
* **Contexto:** Cuando Confluence es administrado por el cliente y la carga de documentación es manual, Git (`docs/`) sigue siendo la única fuente de verdad (*Docs-as-Code*).
* **Qué hace el programador:** Invoca `/export-confluence` (o ejecuta el script directamente con versión):
  ```powershell
  powershell -ExecutionPolicy Bypass -File .\ai-specs\scripts\export-confluence.ps1 -Version "1.0.0"
  ```
* **Artefactos generados automáticamente en `dist\confluence\`** (ignorados por Git):
  * `dist\confluence\md\*.md`: Markdown limpio sin *frontmatter* YAML y con banner de trazabilidad (versión, rama, commit corto y ruta de origen).
  * `dist\confluence\assets\*.svg`: Diagramas Mermaid compilados a **SVG vectorial** mediante `mmdc.cmd` (Confluence Cloud no renderiza bloques ```` ```mermaid ```` sin plugins externos, pero sí muestra archivos `.svg` nativamente).
  * `dist\confluence\docx\*.docx`: Documentos Word generados con Pandoc con las imágenes de diagramas ya incrustadas.
* **Carga en Confluence Cloud:**
  * Para documentos extensos o con diagramas: usar **Importar documento de Word** subiendo `dist\confluence\docx\<documento>.docx`.
  * Para actualización rápida de páginas: copiar y pegar el contenido de `dist\confluence\md\<documento>.md` y arrastrar los diagramas `dist\confluence\assets\*.svg` a la página.

### Etapa 8 — Archivo del Cambio e Integración en Git (`/archive` $\rightarrow$ `/commit`)
* **Qué hace el programador:**
  1. Ejecuta `/archive <change-id>`: el agente consolida las especificaciones delta en las specs principales del proyecto, registra métricas finales (cobertura alcanzada, resultados de verificación) y mueve `openspec/changes/<change-id>/` al historial de archivados.
  2. Ejecuta `/commit` (o abre el Pull Request desde `feat/<change-id>` hacia `main`/`develop`):
     * Si la política del equipo prioriza trazabilidad tarea por tarea en el historial principal, integrar con **Rebase / Merge Commit**.
     * Si el equipo prefiere un único commit por historia en `main` tras haber revisado los micro-commits en el PR, integrar con **Squash & Merge**.

---

## 5. Resumen de Diferencias: Proyecto Nuevo (*Greenfield*) vs. Migración *Legacy*

| Aspecto | Proyecto Nuevo (*Greenfield*) | Migración *Legacy* (`--legacy`) |
| :--- | :--- | :--- |
| **Comando de arranque** | `init-project.ps1` $\rightarrow$ Preset **`[G]`** | `init-project.ps1` $\rightarrow$ Preset **`[L]`** + skill `setup-legacy-migration` |
| **Fuente normativa principal** | `docs/backend-standards.md` | `openspec/config.yaml` (tiene precedencia sobre `backend-standards.md`) |
| **Arquitectura** | Arquitectura Hexagonal (`domain`, `application`, `infrastructure`) | Se preserva la arquitectura existente (ej. Quartz, Strategy, Services, DAOs) |
| **Base de datos** | PostgreSQL + Flyway (`ddl-auto: validate`) + Testcontainers | Motor existente (ej. Oracle / JDBC) sin alterar esquemas ni datos |
| **Idioma de specs y docs** | Inglés (`docs/base-standards.md`) | Español latinoamericano (`es-419`) definido en `openspec/config.yaml` |
| **Cobertura y pruebas** | JUnit 5 + AssertJ + Mockito + ArchUnit + Testcontainers + Pitest | JUnit 5 + Mockito + JaCoCo $\ge 90\%$ por paquete + Postman + Pitest |
| **Comandos OpenSpec** | `/enrich-us` $\rightarrow$ `/new` $\rightarrow$ `/ff` $\rightarrow$ `/apply` $\rightarrow$ `/verify` $\rightarrow$ `/adversarial-review` $\rightarrow$ `/update-docs` $\rightarrow$ `/export-confluence` $\rightarrow$ `/archive` | **Exactamente los mismos comandos** |

---

## 6. Reglas de Oro para el Programador

1. **Nunca compilar sin Maven Wrapper:** Usar siempre `.\mvnw.cmd` en Windows 11 y `./mvnw` en Unix/CI para garantizar reproducibilidad exacta de Maven.
2. **Un cambio = una rama; una tarea = un commit verde:** Nunca acumular decenas de archivos sin commit ni mezclar dos requerimientos en la misma rama.
3. **Ningún ajuste informal fuera de OpenSpec:** Si durante `/apply` o `/verify` cambia un requisito, actualizar primero `specs/` y `tasks.md` antes de modificar código.
4. **Docs-as-Code siempre en Git:** Toda modificación documental se edita en `docs/` y se exporta con `/export-confluence`; nunca editar manualmente solo en Confluence.
