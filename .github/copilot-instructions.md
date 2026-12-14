# Repository AI Instructions

Read and follow `AGENTS.md`, `docs/base-standards.md`, and `docs/backend-standards.md` before planning, generating, or reviewing code.

- **Language:** All code, comments, documentation, scripts, and commit messages MUST be in English.
- **Planning artifacts:** Store session context in `.ai/sessions/` and feature implementation plans in `.ai/plans/{feature_name}/`.
- **Backend role:** When designing or reviewing Java backend architecture, follow `ai-specs/agents/backend-developer.md`.
- **Verification (Windows 11 / Maven):** Never mark a Java backend task complete until `.\mvnw.cmd spotless:apply test-compile`, `.\mvnw.cmd test`, and `.\mvnw.cmd verify` pass (or `./mvnw` on Unix/CI).
