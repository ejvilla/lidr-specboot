# Data Model Documentation (Modern Java 25 & PostgreSQL)

This document defines the canonical data model for the LTI (Learning Tracking Initiative) application, aligned with `docs/backend-standards.md` (**Java 25 LTS**, **Hexagonal Architecture**, **Package by Feature**, **PostgreSQL**, **Flyway**, **MapStruct**, and **JSpecify**).

---

## 1. Type Mapping Standards (Java 25 <-> PostgreSQL)

| Concept | Java 25 Domain Type | PostgreSQL Column Type | Notes |
|---------|---------------------|------------------------|-------|
| Primary / Foreign Keys | Typed `record` Value Object wrapping `UUID` (e.g., `CandidateId(UUID value)`) | `UUID` | Generate UUIDv7 at application/domain level; no auto-increment `SERIAL`/`INT`. |
| Monetary / Exact Decimals | `BigDecimal` | `NUMERIC(12, 2)` | Never use `float` or `double`. |
| Calendar Dates | `LocalDate` | `DATE` | Used for `startDate`, `endDate`, `applicationDeadline`. |
| Timestamps (UTC) | `Instant` | `TIMESTAMPTZ` | Always stored in UTC (`uploadDate`, `applicationDate`, `interviewDate`, `createdAt`, `updatedAt`). |
| Nullability | JSpecify `@NullMarked` package default + `@Nullable` on optional fields | `NOT NULL` / `NULL` | Never use `Optional` as entity/record fields. |
| Closed Enums / States | `enum` or `sealed interface` | `VARCHAR(32)` + `CHECK` constraint | Stored as uppercase English names (`@Enumerated(EnumType.STRING)`). |

---

## 2. Persistence & Hexagonal Boundary Rules

1. **Pure Domain vs JPA `*Entity`:** Domain models live in `<feature>/domain/model/` with zero JPA/Spring annotations. Persistence entities (`*Entity`) live in `<feature>/infrastructure/persistence/` and are mapped via **MapStruct**.
2. **Schema Management:** Every table, index, and constraint is versioned via **Flyway** (`src/main/resources/db/migration/V{n}__{description}.sql`). `spring.jpa.hibernate.ddl-auto` MUST remain `validate`.
3. **N+1 Prevention:** All `@ManyToOne` and `@OneToOne` associations MUST declare `fetch = FetchType.LAZY`.
4. **Audit Columns:** All persistent tables include `created_at TIMESTAMPTZ NOT NULL` and `updated_at TIMESTAMPTZ NOT NULL`.

---

## 3. Feature Modules & Entity Specifications

### Module: `candidate`

#### 3.1 `Candidate` (`candidates`)
Represents a job candidate who applies for positions.

**Fields:**
- `id`: `CandidateId` (`UUID`, PK)
- `firstName`: `String` (`VARCHAR(100)`, NOT NULL)
- `lastName`: `String` (`VARCHAR(100)`, NOT NULL)
- `email`: `Email` Value Object (`VARCHAR(255)`, NOT NULL, UNIQUE)
- `phone`: `@Nullable String` (`VARCHAR(20)`, NULL)
- `address`: `@Nullable String` (`VARCHAR(100)`, NULL)

**Domain Invariants:**
- `firstName` and `lastName`: required, 2-100 characters, alphabetic characters and spaces/hyphens only.
- `email`: required, valid RFC-compliant email format, unique (case-insensitive unique index on `LOWER(email)`).
- `phone`: optional; when present, must match E.164 or configured regional format.
- Maximum of **3** `Education` records per candidate (enforced in the `Candidate` aggregate / use case).

#### 3.2 `Education` (`educations`)
Represents educational background for a candidate.

**Fields:**
- `id`: `EducationId` (`UUID`, PK)
- `candidateId`: `CandidateId` (`UUID`, FK -> `candidates.id`, NOT NULL)
- `institution`: `String` (`VARCHAR(100)`, NOT NULL)
- `title`: `String` (`VARCHAR(250)`, NOT NULL)
- `startDate`: `LocalDate` (`DATE`, NOT NULL)
- `endDate`: `@Nullable LocalDate` (`DATE`, NULL — null if ongoing)

**Domain Invariants:**
- When `endDate` is present, `endDate >= startDate`.

#### 3.3 `WorkExperience` (`work_experiences`)
Represents professional work history for a candidate.

**Fields:**
- `id`: `WorkExperienceId` (`UUID`, PK)
- `candidateId`: `CandidateId` (`UUID`, FK -> `candidates.id`, NOT NULL)
- `company`: `String` (`VARCHAR(100)`, NOT NULL)
- `position`: `String` (`VARCHAR(100)`, NOT NULL)
- `description`: `@Nullable String` (`VARCHAR(200)`, NULL)
- `startDate`: `LocalDate` (`DATE`, NOT NULL)
- `endDate`: `@Nullable LocalDate` (`DATE`, NULL — null if current)

**Domain Invariants:**
- When `endDate` is present, `endDate >= startDate`.

#### 3.4 `Resume` (`resumes`)
Represents uploaded resume file metadata associated with a candidate.

**Fields:**
- `id`: `ResumeId` (`UUID`, PK)
- `candidateId`: `CandidateId` (`UUID`, FK -> `candidates.id`, NOT NULL)
- `filePath`: `String` (`VARCHAR(500)`, NOT NULL)
- `fileType`: `String` (`VARCHAR(50)`, NOT NULL — allowed: `application/pdf`, `application/vnd.openxmlformats-officedocument.wordprocessingml.document`)
- `uploadDate`: `Instant` (`TIMESTAMPTZ`, NOT NULL)

**Domain Invariants:**
- Supported file types: PDF and DOCX, max file size 10 MB (validated at upload boundary).

---

### Module: `company`

#### 3.5 `Company` (`companies`)
Represents organizations posting job positions and employing interviewers.

**Fields:**
- `id`: `CompanyId` (`UUID`, PK)
- `name`: `String` (`VARCHAR(150)`, NOT NULL, UNIQUE)

#### 3.6 `Employee` (`employees`)
Represents company staff authorized to conduct interviews.

**Fields:**
- `id`: `EmployeeId` (`UUID`, PK)
- `companyId`: `CompanyId` (`UUID`, FK -> `companies.id`, NOT NULL)
- `name`: `String` (`VARCHAR(150)`, NOT NULL)
- `email`: `Email` (`VARCHAR(255)`, NOT NULL, UNIQUE)
- `role`: `String` (`VARCHAR(100)`, NOT NULL)
- `active`: `boolean` (`BOOLEAN`, NOT NULL, DEFAULT `true`)

---

### Module: `hiring`

#### 3.7 `InterviewType` (`interview_types`)
Catalog of interview categories (e.g., `Technical`, `HR`, `Behavioral`).

**Fields:**
- `id`: `InterviewTypeId` (`UUID`, PK)
- `name`: `String` (`VARCHAR(100)`, NOT NULL, UNIQUE)
- `description`: `@Nullable String` (`TEXT`, NULL)

#### 3.8 `InterviewFlow` (`interview_flows`)
Reusable sequence of interview steps defining a hiring pipeline.

**Fields:**
- `id`: `InterviewFlowId` (`UUID`, PK)
- `description`: `@Nullable String` (`VARCHAR(255)`, NULL)

#### 3.9 `InterviewStep` (`interview_steps`)
Ordered stage within an `InterviewFlow`.

**Fields:**
- `id`: `InterviewStepId` (`UUID`, PK)
- `interviewFlowId`: `InterviewFlowId` (`UUID`, FK -> `interview_flows.id`, NOT NULL)
- `interviewTypeId`: `InterviewTypeId` (`UUID`, FK -> `interview_types.id`, NOT NULL)
- `name`: `String` (`VARCHAR(100)`, NOT NULL)
- `orderIndex`: `int` (`INTEGER`, NOT NULL, `CHECK (order_index >= 0)`)

**Constraints:**
- Unique constraint on `(interview_flow_id, order_index)`.

#### 3.10 `Position` (`positions`)
Represents an open or historical job position.

**Fields:**
- `id`: `PositionId` (`UUID`, PK)
- `companyId`: `CompanyId` (`UUID`, FK -> `companies.id`, NOT NULL)
- `interviewFlowId`: `InterviewFlowId` (`UUID`, FK -> `interview_flows.id`, NOT NULL)
- `title`: `String` (`VARCHAR(100)`, NOT NULL)
- `description`: `String` (`TEXT`, NOT NULL)
- `status`: `PositionStatus` (`VARCHAR(32)`, NOT NULL, DEFAULT `'DRAFT'` — values: `DRAFT`, `OPEN`, `HIRED`, `CLOSED`)
- `visible`: `boolean` (`BOOLEAN`, NOT NULL, DEFAULT `false`)
- `location`: `String` (`VARCHAR(150)`, NOT NULL)
- `jobDescription`: `String` (`TEXT`, NOT NULL)
- `requirements`: `@Nullable String` (`TEXT`, NULL)
- `responsibilities`: `@Nullable String` (`TEXT`, NULL)
- `salaryMin`: `@Nullable BigDecimal` (`NUMERIC(12, 2)`, NULL, `CHECK (salary_min >= 0)`)
- `salaryMax`: `@Nullable BigDecimal` (`NUMERIC(12, 2)`, NULL, `CHECK (salary_max >= 0)`)
- `employmentType`: `@Nullable String` (`VARCHAR(50)`, NULL — e.g., `FULL_TIME`, `PART_TIME`, `CONTRACT`)
- `benefits`: `@Nullable String` (`TEXT`, NULL)
- `companyDescription`: `@Nullable String` (`TEXT`, NULL)
- `applicationDeadline`: `@Nullable LocalDate` (`DATE`, NULL)
- `contactInfo`: `@Nullable String` (`VARCHAR(255)`, NULL)

**Domain Invariants:**
- When both `salaryMin` and `salaryMax` are present, `salaryMax.compareTo(salaryMin) >= 0`.
- `applicationDeadline`, when set on creation/publication, must be in the future.

#### 3.11 `Application` (`applications`)
Represents a candidate's application to a specific position.

**Fields:**
- `id`: `ApplicationId` (`UUID`, PK)
- `positionId`: `PositionId` (`UUID`, FK -> `positions.id`, NOT NULL)
- `candidateId`: `CandidateId` (`UUID`, FK -> `candidates.id`, NOT NULL)
- `currentInterviewStepId`: `InterviewStepId` (`UUID`, FK -> `interview_steps.id`, NOT NULL)
- `applicationDate`: `Instant` (`TIMESTAMPTZ`, NOT NULL)
- `notes`: `@Nullable String` (`TEXT`, NULL)

**Constraints:**
- Unique constraint on `(position_id, candidate_id)` to prevent duplicate active applications.

#### 3.12 `Interview` (`interviews`)
Represents an individual interview session within an application.

**Fields:**
- `id`: `InterviewId` (`UUID`, PK)
- `applicationId`: `ApplicationId` (`UUID`, FK -> `applications.id`, NOT NULL)
- `interviewStepId`: `InterviewStepId` (`UUID`, FK -> `interview_steps.id`, NOT NULL)
- `employeeId`: `EmployeeId` (`UUID`, FK -> `employees.id`, NOT NULL)
- `interviewDate`: `Instant` (`TIMESTAMPTZ`, NOT NULL)
- `result`: `@Nullable String` (`VARCHAR(50)`, NULL)
- `score`: `@Nullable Integer` (`INTEGER`, NULL, `CHECK (score BETWEEN 0 AND 100)`)
- `notes`: `@Nullable String` (`TEXT`, NULL)

---

## 4. Entity Relationship Diagram (PostgreSQL Types)

```mermaid
erDiagram
    candidates {
        uuid id PK
        varchar first_name
        varchar last_name
        varchar email UK
        varchar phone
        varchar address
        timestamptz created_at
        timestamptz updated_at
    }
    educations {
        uuid id PK
        uuid candidate_id FK
        varchar institution
        varchar title
        date start_date
        date end_date
    }
    work_experiences {
        uuid id PK
        uuid candidate_id FK
        varchar company
        varchar position
        varchar description
        date start_date
        date end_date
    }
    resumes {
        uuid id PK
        uuid candidate_id FK
        varchar file_path
        varchar file_type
        timestamptz upload_date
    }
    companies {
        uuid id PK
        varchar name UK
    }
    employees {
        uuid id PK
        uuid company_id FK
        varchar name
        varchar email UK
        varchar role
        boolean active
    }
    interview_types {
        uuid id PK
        varchar name UK
        text description
    }
    interview_flows {
        uuid id PK
        varchar description
    }
    interview_steps {
        uuid id PK
        uuid interview_flow_id FK
        uuid interview_type_id FK
        varchar name
        integer order_index
    }
    positions {
        uuid id PK
        uuid company_id FK
        uuid interview_flow_id FK
        varchar title
        text description
        varchar status
        boolean visible
        varchar location
        text job_description
        numeric salary_min
        numeric salary_max
        varchar employment_type
        date application_deadline
    }
    applications {
        uuid id PK
        uuid position_id FK
        uuid candidate_id FK
        uuid current_interview_step_id FK
        timestamptz application_date
        text notes
    }
    interviews {
        uuid id PK
        uuid application_id FK
        uuid interview_step_id FK
        uuid employee_id FK
        timestamptz interview_date
        varchar result
        integer score
        text notes
    }

    candidates ||--o{ educations : "has"
    candidates ||--o{ work_experiences : "has"
    candidates ||--o{ resumes : "uploads"
    candidates ||--o{ applications : "submits"

    companies ||--o{ employees : "employs"
    companies ||--o{ positions : "publishes"

    interview_types ||--o{ interview_steps : "classifies"
    interview_flows ||--o{ interview_steps : "defines"
    interview_flows ||--o{ positions : "guides"

    positions ||--o{ applications : "receives"
    applications ||--o{ interviews : "schedules"

    interview_steps ||--o{ applications : "current_step"
    interview_steps ||--o{ interviews : "conducted_at"

    employees ||--o{ interviews : "conducts"
```
