---
name: mutation-testing
description: Verify test effectiveness in Modern Java (Java 25 / Maven / JUnit 5) using PIT (Pitest) targeted mutation testing and AI-assisted triage. Use when reviewing a branch for weak or missing tests, when adversarial-review runs its test-effectiveness pass, or after TDD to strengthen assertions beyond line coverage.
author: LIDR.co (Adapted for Modern Java 25 / Maven)
version: 2.0.0
---

# mutation-testing Skill (Java 25 / Maven / Pitest)

Answer: **"Would our tests catch a small, deliberate bug in this change?"**

Line coverage (JaCoCo) only shows what code executed. Mutation analysis verifies whether tests would **detect** a behavioral change. A Java suite with 90% line coverage can still miss critical domain bugs.

Prefer **targeted PIT (Pitest) runs** on changed classes + AI-assisted triage of the **top 5-10 critical survivors** over chasing a 100% mutation score across the whole codebase.

## Core Concept

1. Introduce a small change (**mutant**) into production bytecode (via **PIT / Pitest**) or mentally when PIT is not yet configured.
2. Run focused unit tests (JUnit 5 + AssertJ + Mockito) to see if they **fail**.
3. Classify the outcome:

| State | Meaning | Action |
|-------|---------|--------|
| **KILLED** | A unit test failed | Effective — no action |
| **SURVIVED** | All tests still passed | Strengthen assertion or add a behavior test |
| **NO_COVERAGE** | No test exercises the path | Add a unit test for the behavior |
| **TIMED_OUT** | Infinite loop / deadlock detected | Treated as killed |
| **EQUIVALENT** | Observable behavior unchanged | Document and accept |

## When to Use

- Always when invoked from **`adversarial-review` Step 3** on a branch/PR that changes production Java code.
- After TDD GREEN, to verify that AssertJ assertions kill relevant mutants.
- When reviewing a branch with high coverage but weak assertions.
- When validating that a refactor did not dilute test detection power.

Skip deep analysis when the branch touches only docs, OpenSpec artifacts, skills, Flyway SQL-only migrations, or generated sources.

## Non-Goals

- Do **not** run Pitest across the entire repository on every PR; scope it strictly to changed classes or packages.
- Do **not** chase 100% mutation score; equivalent and logging-only survivors may be documented and accepted.
- Do **not** mutate generated code (`target/generated-sources/**`, OpenAPI DTOs, MapStruct generated mappers) or Spring Boot bootstrap classes.

## Branch Analysis Process

### 1. Identify Changed Production Java Files

```powershell
# Windows 11 (PowerShell) or Git Bash
git diff main...HEAD --name-only -- "src/main/java/**/*.java" ":(exclude)**/*Application.java"
```

Prefer the merge base vs `main` on long-lived branches (`git merge-base main HEAD`).

### 2. Prioritize Subjects (Hexagonal Architecture)

| Priority | Paths / kinds |
|----------|----------------|
| **High** | `**/domain/**` (entities, `record` compact constructors/invariants, `sealed` state transitions, `BigDecimal` math, `Instant`/`LocalDate` rules), `**/application/**` (use cases, orchestration, authz checks) |
| **Medium** | `**/infrastructure/web/**` (custom validators, `ProblemDetail` mapping), custom `JdbcClient` / persistence adapters with branching |
| **Low / skip** | Pure DTO `record`s without logic, MapStruct interfaces, OpenAPI-generated code, Spring `@Configuration` wiring, `*Application.java` |

Cap actionable survivors at roughly **top 5-10** critical gaps.

### 3. Run Targeted PIT (Pitest) via Maven (or Mental Triage Fallback)

If `pitest-maven` (with `pitest-junit5-plugin`) is configured in `pom.xml`, run PIT scoped to changed packages:

```powershell
# PowerShell (Windows 11)
.\mvnw.cmd test-compile org.pitest:pitest-maven:mutationCoverage `
  "-DtargetClasses=com.company.app.<feature>.domain.*,com.company.app.<feature>.application.*" `
  "-DtargetTests=com.company.app.<feature>.*Test" `
  "-DoutputFormats=XML,HTML"
```

Inspect `target/pit-reports/mutations.xml` (or `index.html`).

> **Fallback (if Pitest is not configured in `pom.xml`):** Perform mental mutation analysis using the operators below. Do not modify `pom.xml` silently without user confirmation; note the missing Pitest plugin as an optional recommendation.

### 4. Triage Survivors & Record Findings

For each prioritized survivor, verify:
1. Does a fast unit test (`*Test.java`) exercise this path?
2. Is the assertion specific enough (exact value, state, exception type, or mock argument) — not just `assertDoesNotThrow` or `isNotNull()`?
3. Is it an equivalent mutant (e.g., log string or unreachable defensive branch)?

Feed real gaps into the `adversarial-review` findings table (Area `tests/mutation`).

## Universal & Java 25 Mutation Operators

| Category | Original | Mutant | Strong Test Requirement |
|----------|----------|--------|-------------------------|
| Arithmetic / `BigDecimal` | `a.add(b)` / `a * b` | `a.subtract(b)` / `a / b` | Non-identity operands (`!= 0`, `!= 1`) |
| Boundaries | `a < b` / `cmp >= 0` | `a <= b` / `cmp > 0` | Exact equality at the boundary |
| Boolean & `switch` guards | `a && b` / `when cond` | `a \|\| b` / negated guard | Mixed truth values (one true, one false) |
| Return / Void / Guard | `return x;` / `if (bad) throw` / `port.save(x)` | `return null;` / guard removed / call removed | Assert exact value (`isEqualTo`, `containsExactly`), `assertThatThrownBy`, and `verify(port).save(argThat(...))` |

## Java 25 / JUnit 5 / AssertJ Notes

- Use **AssertJ** fluent assertions (`isEqualTo`, `isEqualByComparingTo`, `containsExactly`, `assertThatThrownBy(...).isInstanceOf(...)`).
- Never stop at `assertThat(result).isPresent()`; assert `contains(expected)`.
- Test `record` compact constructor invariants directly with boundary inputs.
- Do **not** rely on slow Testcontainers `*IT.java` or Playwright E2E tests as primary mutant killers for domain logic.

## Survivor Categorization and Severity

| Category | Description | Adversarial severity guidance |
|----------|-------------|-------------------------------|
| Survived — domain / authz / money / invariant | Tests would not catch a meaningful business logic flip | **Major** (or **Blocker** if security/privacy/money) |
| Survived — weak assertion | Path covered but AssertJ/Mockito check is too loose | **Major** if acceptance-critical; else **Minor** |
| No coverage | Changed production path untested | **Major** when behavior is required by the change |
| Survived — logging / message copy only | SLF4J log string or non-contract message mutant | **Minor** or **Question** |
| Equivalent | No observable behavioral difference | Document; do not inflate score pressure |

## Output

Findings suitable for the `adversarial-review` table:

| Severity | Area | Finding | Evidence | Suggested fix |
|----------|------|---------|----------|---------------|
| Major | tests/mutation | `<mutant summary>` | `<Class#method:line>` + why tests pass | Unit test / AssertJ assertion (and code if needed) |

Optionally, during OpenSpec verification, write a short report to:
`openspec/changes/<change>/reports/YYYY-MM-DD-mutation-analysis.md`
