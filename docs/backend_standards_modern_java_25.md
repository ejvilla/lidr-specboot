# Backend Standards (Modern Java 25 & Maven)

> **Propósito:** Este documento es la fuente de verdad para cualquier agente de IA o desarrollador que escriba, modifique o revise código backend en este repositorio. Toda implementación debe cumplir estrictamente estas reglas antes de considerarse terminada.

---

## 1. Tech Stack & Runtime

* **Lenguaje:** **Java 25 LTS** (por defecto). Solo se permite usar una versión LTS anterior (ej. Java 21) si una dependencia crítica del negocio aún no ofrece soporte para Java 25, debiendo documentarse explícitamente la excepción en el `pom.xml` y en el `README.md`.
* **Build Tool:** **Maven** exclusivamente, ejecutado siempre mediante el Maven Wrapper (`./mvnw`). Prohibido introducir configuraciones de Gradle o asumir instalaciones globales de `mvn`.
* **Framework (Condicional):** **Spring Boot 4.2+** (Spring Framework 7+ / Jakarta EE 11) **únicamente cuando el proyecto requiera un framework aplicacional** (APIs REST, microservicios, integración de datos, mensajería). Para librerías de dominio puras, CLIs o utilidades ligeras, mantener el proyecto libre de Spring.
* **Concurrencia:**
  * Habilitar *Virtual Threads* (Project Loom) vía `spring.threads.virtual.enabled=true` en aplicaciones Spring Boot.
  * Aprovechar la eliminación de *thread pinning* en bloques `synchronized` de Java 24/25 (JEP 491), y preferir **Structured Concurrency** y **Scoped Values** en lugar de `ThreadLocal` para propagación de contexto.
* **Base de Datos y Migraciones:** PostgreSQL (por defecto) + **Flyway** (o Liquibase). En proyectos con JPA/Hibernate, `spring.jpa.hibernate.ddl-auto` DEBE ser `validate` en todos los entornos (nunca `update` ni `create`).

---

## 2. Arquitectura y Estructura de Paquetes

Se adopta **Arquitectura Hexagonal (Ports & Adapters)** organizada por **Package by Feature** y reforzada con **Spring Modulith** (en proyectos con Spring Boot) y **ArchUnit**.

### Estructura Estándar por Módulo
Evitar paquetes horizontales globales (`controllers/`, `services/`, `repositories/`). Cada capacidad de negocio vive en su propio módulo aislado:

```text
com.company.app
├── shared/                     # Primitivas de dominio compartidas, excepciones base, configuración global
└── <feature>/                  # Ej: orders, billing, users
    ├── domain/                 # Núcleo puro (SIN dependencias de Spring, JPA ni Jackson)
    │   ├── model/              # Entidades de dominio, Value Objects (records), Eventos
    │   ├── port/
    │   │   ├── in/             # Casos de uso (Interfaces de entrada)
    │   │   └── out/            # Repositorios y clientes externos (Interfaces de salida)
    │   └── exception/          # Excepciones de negocio tipadas (sealed hierarchy)
    ├── application/            # Implementación de casos de uso (orquestación, transacciones)
    └── infrastructure/         # Adaptadores concretos
        ├── web/                # Controllers REST, DTOs (o generados por OpenAPI), Mappers
        ├── persistence/        # Entidades JPA, Spring Data Repositories, Adaptadores de salida
        └── messaging/          # Productores/Consumidores (Kafka, RabbitMQ, Spring Events)
```

### Reglas de Fronteras
1. **Dominio puro:** Ninguna clase dentro de `domain/` puede importar `org.springframework.*`, `jakarta.persistence.*` ni `com.fasterxml.jackson.*`.
2. **Comunicación entre módulos:** Los módulos solo pueden comunicarse a través de sus puertos de entrada (`port.in`) o mediante eventos de dominio asíncronos (Application Events / Outbox Pattern). Prohibido inyectar repositorios o adaptadores de otro módulo.

---

## 3. Modismos de Java 25 y Estándares de Código

### Obligatorio
* **Null-Safety Estático (JSpecify):** Adoptar anotaciones de **JSpecify** (`@NullMarked` a nivel de paquete en `package-info.java` y `@Nullable` donde corresponda), alineado con el soporte nativo de Spring Framework 7 / Boot 4.
* **Records e Inmutabilidad:** Usar `record` para todos los DTOs, *Commands*, *Queries*, *Value Objects* y eventos de dominio. Validar invariantes en el constructor compacto.
* **Sealed Types & Pattern Matching:** Usar `sealed interface` / `sealed class`, *Pattern Matching* exhaustivo en `switch` (incluyendo patrones primitivos y *unnamed variables* `_` cuando el valor no se utilice) para modelar estados de negocio y jerarquías cerradas de errores.
* **Constructores Flexibles (Java 25):** Validar argumentos o preparar cálculos *antes* de invocar `super(...)` o `this(...)` (*Flexible Constructor Bodies*) en lugar de crear métodos estáticos auxiliares artificiales.
* **Inyección por Constructor:** En proyectos con Spring, todas las dependencias se inyectan exclusivamente por constructor (prohibido `@Autowired` en campos o setters).
* **Tipos de datos precisos:**
  * Fechas y horas: `Instant`, `OffsetDateTime` o `LocalDate` (prohibido `java.util.Date` y `Calendar`).
  * Dinero y precisión decimal: `BigDecimal` (prohibido `double`/`float`).
  * Identificadores: `UUID` (preferiblemente UUIDv7) o Value Objects tipados (`record OrderId(UUID value) {}`).
* **Colecciones inmutables:** Preferir `List.of()`, `Set.of()`, `Map.of()` y `.toList()` en lugar de `Collectors.toList()`.

### Prohibido (Anti-patrones comunes)
* **Prohibido `@Data` de Lombok en entidades JPA:** Rompe `equals`/`hashCode`, provoca `StackOverflowError` en relaciones bidireccionales y dispara cargas *lazy* accidentales en `toString()`. Preferir Java 25 puro (`record`s y clases explícitas).
* **Prohibido `Optional` como parámetro de método o campo de clase:** `Optional` solo debe usarse como tipo de retorno.
* **Prohibido retornar `null` en colecciones:** Devolver siempre colecciones inmutables vacías (`List.of()`).
* **Prohibido capturar `Exception` o `Throwable` genéricos** para silenciarlos.

---

## 4. API REST & Contract-First (Si aplica Spring Boot)

* **Fuente de verdad:** `docs/api-spec.yml` (OpenAPI 3.1). Todo cambio en endpoints debe reflejarse primero en la especificación.
* **Generación de contratos:** Utilizar `openapi-generator-maven-plugin` (configurado con `interfaceOnly=true` y generación de Java `record`s) para que los controladores implementen la interfaz generada y el compilador garantice la sincronización.
* **Validación:** Usar Jakarta Bean Validation (`@Valid`, `@NotBlank`, `@Positive`, etc.) en la capa web para validación sintáctica; las reglas de negocio se validan en el dominio.
* **Manejo de Errores (RFC 7807):** Utilizar `@RestControllerAdvice` devolviendo el tipo nativo de Spring **`ProblemDetail`** (`application/problem+json`). Nunca exponer *stack traces* ni detalles internos de base de datos en las respuestas HTTP.

---

## 5. Persistencia y Acceso a Datos

* **Separación de Modelos:** Las entidades JPA (`*Entity`) viven en `infrastructure/persistence/` y se mapean al modelo de dominio mediante **MapStruct** (generación en tiempo de compilación, sin reflexión en runtime).
* **Prevención de N+1:** Toda relación `@ManyToOne` y `@OneToOne` debe configurarse explícitamente con `fetch = FetchType.LAZY`. Usar `@EntityGraph` o `JOIN FETCH` en JPQL cuando se requieran relaciones cargadas.
* **Transacciones:** Colocar `@Transactional` en los casos de uso (`application/`), nunca en controladores ni repositorios. Marcar las consultas de solo lectura con `@Transactional(readOnly = true)` para optimizar el *dirty checking* de Hibernate.
* **Consultas complejas:** Para reportes o lecturas de alto rendimiento, preferir proyecciones basadas en `record`s o `JdbcClient` en lugar de cargar grafos completos de entidades JPA.

---

## 6. Estrategia de Testing

Todo cambio funcional debe incluir tests automatizados siguiendo esta pirámide:

1. **Tests Unitarios (`*Test.java`):**
   * Herramientas: **JUnit 5**, **AssertJ** (prohibido `assertEquals` de JUnit cuando exista una aserción fluida), **Mockito**.
   * Alcance: Dominio y casos de uso. Deben ejecutarse en milisegundos sin levantar el contexto de Spring.
2. **Tests de Integración (`*IT.java`):**
   * Herramientas: **Testcontainers** (PostgreSQL, Kafka, Redis reales en Docker) con `@ServiceConnection`.
   * Prohibido usar H2 en memoria para simular PostgreSQL en tests de integración.
   * Usar `@WebMvcTest` para probar contratos web y validaciones de forma aislada.
3. **Tests de Arquitectura:**
   * Validar con **ArchUnit** (y `ApplicationModules.of(Application.class).verify()` si se usa **Spring Modulith**) que no existan dependencias cíclicas ni fugas de infraestructura hacia `domain/`.
4. **Mutation Testing:**
   * Validar la calidad real de la suite de dominio con **PIT (Pitest)** vía `pitest-maven` cuando se modifique lógica crítica de negocio.

---

## 7. Observabilidad, Seguridad y Calidad de Código

* **Logging:** Usar **SLF4J** con logging estructurado (JSON en producción). Prohibido `System.out.println` y concatenación de strings en logs (usar placeholders `{}`). Nunca loguear PII, tokens ni contraseñas.
* **Métricas y Trazas:** Instrumentación vía **Micrometer + OpenTelemetry** y endpoints de salud en **Spring Boot Actuator** (`/actuator/health/liveness`, `/actuator/health/readiness`) en servicios Spring Boot.
* **Formateo y Análisis Estático:**
  * Formateo automático obligatorio con **Spotless** (`spotless-maven-plugin` con Google Java Format o Palantir Java Format).
  * El compilador (`maven-compiler-plugin`) debe ejecutarse con warnings estrictos (`-Xlint:all`).

---

## 8. Checklist de Verificación para Agentes de IA

Antes de dar por finalizada cualquier tarea o abrir un commit/PR, el agente DEBE ejecutar y verificar que pasen sin errores usando el wrapper de Maven:

```bash
# 1. Formateo automático (Spotless) y compilación estricta (Java 25)
./mvnw spotless:apply test-compile

# 2. Tests unitarios y de arquitectura (ArchUnit / Spring Modulith)
./mvnw test

# 3. Tests de integración (Testcontainers) y verificación completa
./mvnw verify
```