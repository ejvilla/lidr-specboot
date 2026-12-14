# Backend Standards (Modern Java 25 & Maven)

> **Purpose:** This document is the single source of truth for any AI agent or developer writing, modifying, or reviewing Java backend code in this repository. All implementations must strictly comply with these rules before a task is marked complete.

---

## 1. Tech Stack & Runtime

* **Language:** **Java 25 LTS** by default. Using an older LTS version (e.g., Java 21) is permitted only when a critical business dependency does not yet support Java 25; the exception must be documented in the module README or ADR.
* **Build Tool:** **Maven exclusively**, always executed via the Maven Wrapper (`./mvnw` on Unix/Git Bash/CI, `.\mvnw.cmd` on Windows 11 PowerShell/CMD). Never introduce Gradle files or assume a globally installed `mvn`.
* **Framework (Conditional):** **Spring Boot 4.2+** (Spring Framework 7+ / Jakarta EE 11) **only when the module requires an application framework** (REST APIs, microservices, data persistence, messaging, scheduling). Keep pure domain libraries, CLI utilities, and lightweight tools free of Spring dependencies.
* **Concurrency:**
  * Enable Virtual Threads via `spring.threads.virtual.enabled=true` in Spring Boot applications.
  * Leverage Java 24/25 improvements that eliminate `synchronized` virtual-thread pinning (JEP 491), and prefer **Structured Concurrency** and **Scoped Values** over `ThreadLocal` for context propagation.
* **Database & Migrations:** PostgreSQL (default) + **Flyway** (or Liquibase). When JPA/Hibernate is used, `spring.jpa.hibernate.ddl-auto` MUST be set to `validate` in all environments (never `update` or `create`).

---

## 2. Architecture & Package Structure

Adopt **Hexagonal Architecture (Ports & Adapters)** organized by **Package by Feature**, reinforced with **Spring Modulith** (when Spring Boot is used) and **ArchUnit**.

### Standard Feature Module Layout
Avoid global horizontal layer packages (`controllers/`, `services/`, `repositories/`). Each business capability lives in its own isolated package:

```text
com.company.app
├── shared/                     # Shared domain primitives, base exceptions, global config
└── <feature>/                  # e.g., orders, billing, users
    ├── domain/                 # Pure domain core (ZERO Spring, JPA, or Jackson imports)
    │   ├── model/              # Domain entities, Value Objects (records), Domain Events
    │   ├── port/
    │   │   ├── in/             # Use case interfaces (input ports)
    │   │   └── out/            # Repository and external gateway interfaces (output ports)
    │   └── exception/          # Typed business exceptions / sealed error hierarchies
    ├── application/            # Use case implementations (orchestration, @Transactional)
    └── infrastructure/         # Concrete adapters
        ├── web/                # Thin REST controllers, OpenAPI DTOs, ProblemDetail handlers
        ├── persistence/        # JPA *Entity classes, Spring Data repositories, MapStruct mappers
        └── messaging/          # Event publishers/consumers (Kafka, RabbitMQ, Spring Events)
```

### Boundary Rules
1. **Pure Domain:** No class inside `domain/` may import `org.springframework.*`, `jakarta.persistence.*`, or `com.fasterxml.jackson.*`.
2. **Inter-Module Communication:** Feature modules may communicate only through input ports (`port.in`) or asynchronous domain events (Application Events / Outbox Pattern). Never inject another module's repository or persistence adapter directly.

---

## 3. Modern Java 25 Idioms & Prohibitions

### Mandatory
* **Static Null-Safety (JSpecify):** Use **JSpecify** annotations (`@NullMarked` at package level in `package-info.java`, `@Nullable` where null is explicitly allowed), aligned with Spring Framework 7 / Boot 4.2+.
* **Records & Immutability:** Use `record` for all DTOs, Commands, Queries, Value Objects, and Domain Events. Validate invariants inside compact constructors.
* **Sealed Types & Pattern Matching:** Use `sealed interface` / `sealed class` with exhaustive `switch` expressions (including primitive patterns and unnamed variables `_` when values are unused) for domain state machines and closed error hierarchies.
* **Flexible Constructor Bodies (Java 25):** Validate arguments and compute derived values *before* invoking `super(...)` or `this(...)` instead of writing artificial static helper methods.
* **Constructor Injection Only:** In Spring-managed beans, inject all dependencies exclusively through constructors (no field or setter `@Autowired`).
* **Precise Data Types:**
  * Date/Time: `Instant`, `OffsetDateTime`, or `LocalDate` (never `java.util.Date` or `Calendar`).
  * Money & exact decimals: `BigDecimal` (never `double` or `float`).
  * Identifiers: `UUID` (prefer UUIDv7) wrapped in typed Value Objects (e.g., `record OrderId(UUID value) {}`).
* **Immutable Collections:** Prefer `List.of()`, `Set.of()`, `Map.of()`, and `Stream.toList()` over mutable collectors.

### Forbidden Anti-Patterns
* **NO Lombok `@Data` on JPA entities:** Breaks `equals`/`hashCode`, causes `StackOverflowError` on bidirectional relations, and triggers accidental lazy loading in `toString()`. Prefer pure Java 25 (`record`s and explicit classes).
* **NO `Optional` as method parameter or class field:** Use `Optional` strictly as a return type.
* **NO returning `null` for collections:** Always return empty immutable collections (`List.of()`, `Set.of()`, `Map.of()`).
* **NO catching generic `Exception` or `Throwable`** to silently swallow errors.

---

## 4. REST API & Contract-First

* **Source of Truth:** `docs/api-spec.yml` (OpenAPI 3.1). Every endpoint change must be specified in `api-spec.yml` first.
* **Contract Generation:** Use `openapi-generator-maven-plugin` (`interfaceOnly=true` with Java `record` models) so controllers implement generated interfaces and the compiler guarantees contract alignment.
* **Validation:** Apply Jakarta Bean Validation (`@Valid`, `@NotBlank`, `@Positive`, etc.) at the web boundary for syntactic validation; enforce business invariants inside the domain layer.
* **Error Handling (RFC 7807):** Centralize error mapping via `@RestControllerAdvice` returning Spring's native **`ProblemDetail`** (`application/problem+json`). Never expose stack traces or internal SQL/database details.

---

## 5. Persistence & Data Access

* **Model Separation:** JPA entities (`*Entity`) live exclusively in `infrastructure/persistence/` and map to/from domain models via **MapStruct** (compile-time code generation, zero runtime reflection).
* **N+1 Prevention:** Explicitly set `fetch = FetchType.LAZY` on all `@ManyToOne` and `@OneToOne` associations. Use `@EntityGraph` or `JOIN FETCH` in JPQL when associations are required.
* **Transactions:** Place `@Transactional` on application use cases (`application/`), never on controllers or repositories. Mark read-only use cases with `@Transactional(readOnly = true)`.
* **Read-Heavy Queries:** Prefer `record` projections or Spring's `JdbcClient` for reporting and high-throughput reads instead of loading full JPA entity graphs.

---

## 6. Testing Strategy

Every functional change must include automated tests following this pyramid:

1. **Unit Tests (`*Test.java`):**
   * Stack: **JUnit 5**, **AssertJ** (prefer fluent assertions over JUnit `assertEquals`), **Mockito**.
   * Scope: Domain and application use cases. Must run in milliseconds without starting a Spring context.
2. **Integration Tests (`*IT.java`):**
   * Stack: **Testcontainers** (real PostgreSQL, Kafka, Redis in Docker) with Spring Boot `@ServiceConnection`.
   * Never use in-memory H2 to emulate PostgreSQL in integration tests.
   * Use `@WebMvcTest` for isolated web contract and validation tests.
3. **Architecture Tests:**
   * Enforce hexagonal boundaries and module encapsulation with **ArchUnit** and **Spring Modulith** (`ApplicationModules.of(Application.class).verify()`).
4. **Mutation Testing:**
   * Run targeted **PIT (Pitest)** analysis (`ai-specs/skills/mutation-testing/SKILL.md`) on critical domain and application logic.

---

## 7. Observability, Security & Code Quality

* **Logging:** Use **SLF4J** with structured JSON logging in production. Never use `System.out.println` or string concatenation in logs (use `{}` placeholders). Never log PII, secrets, or tokens.
* **Metrics & Tracing:** Instrument with **Micrometer + OpenTelemetry** and expose health probes via **Spring Boot Actuator** (`/actuator/health/liveness`, `/actuator/health/readiness`).
* **Formatting & Static Analysis:**
  * Automatic code formatting via **Spotless** (Google Java Format or Palantir Java Format).
  * Strict compiler warnings enabled (`-Xlint:all`).

---

## 8. Mandatory Verification Checklist for AI Agents

Before completing any task or creating a commit/PR, run and verify all checks pass using the Maven Wrapper:

```powershell
# Windows 11 (PowerShell — primary IDE environment)
.\mvnw.cmd spotless:apply test-compile
.\mvnw.cmd test
.\mvnw.cmd verify
```

```bash
# Git Bash / Linux / macOS / CI
./mvnw spotless:apply test-compile
./mvnw test
./mvnw verify
```
