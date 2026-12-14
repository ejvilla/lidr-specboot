---
applyTo: "**/*.java,**/pom.xml"
---

# Modern Java Backend Instructions

Follow `docs/backend-standards.md` as the single source of truth for all Java backend code in this repository.

## Core Stack
- **Java:** Java 25 LTS by default (document any exception requiring Java 21).
- **Build:** Maven only via `.\mvnw.cmd` (Windows 11 PowerShell) or `./mvnw` (Git Bash/CI). Never introduce Gradle files.
- **Framework:** Spring Boot 4.2+ (Spring Framework 7+ / Jakarta EE 11) **only when the module requires an application framework** (REST APIs, microservices, persistence, messaging). Keep pure domain libraries and CLIs framework-free.

## Architecture & Boundaries
- Use **Hexagonal Architecture (Ports & Adapters)** organized by **Package by Feature** (`<feature>/domain`, `<feature>/application`, `<feature>/infrastructure`).
- Keep `domain/` 100% pure: ZERO imports from `org.springframework.*`, `jakarta.persistence.*`, or `com.fasterxml.jackson.*`.
- Cross-module communication is allowed only via input ports (`port.in`) or domain events (Spring Modulith).

## Java 25 Idioms & Prohibitions
- Use `record` for DTOs, Commands, Queries, Value Objects, and Domain Events.
- Use `sealed interface`/`sealed class` with exhaustive `switch` pattern matching for domain states and typed business errors.
- Use **Flexible Constructor Bodies** (Java 25) for pre-super validation and **JSpecify** (`@NullMarked`, `@Nullable`) for static null-safety.
- Use constructor-only dependency injection (no field `@Autowired`).
- Prefer `Instant`/`OffsetDateTime`/`LocalDate`, `BigDecimal` for money, and typed `UUID` Value Objects.
- **FORBIDDEN:** Lombok `@Data` on JPA entities, `Optional` as method parameters or fields, returning `null` collections (use `List.of()`), and swallowing generic `Exception`.

## API, Persistence & Testing
- Follow OpenAPI 3.1 contract-first (`docs/api-spec.yml`) and map errors centrally to **RFC 7807 (`ProblemDetail`)**.
- Separate JPA `*Entity` classes from domain models using **MapStruct**. Configure `@ManyToOne` / `@OneToOne` with `FetchType.LAZY`.
- Schema changes require versioned **Flyway** (or Liquibase) migrations; `ddl-auto` must always be `validate`.
- Write unit tests with **JUnit 5 + AssertJ + Mockito**, integration tests with **Testcontainers** (`@ServiceConnection`, never H2), and architecture tests with **ArchUnit / Spring Modulith**.
- Verify changes with `.\mvnw.cmd spotless:apply test-compile`, `.\mvnw.cmd test`, and `.\mvnw.cmd verify`.
