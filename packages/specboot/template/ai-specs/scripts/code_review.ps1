<#
.SYNOPSIS
    Runs Java 25 / Maven quality gates and optionally generates an AI-assisted code review report.

.DESCRIPTION
    Windows 11 PowerShell equivalent of ai-specs/scripts/code_review.sh adapted for Modern Java.
    Executes Spotless formatting checks, compilation, unit/architecture tests (and optional verify
    with Testcontainers), then invokes the 'agent' CLI if available in PATH.

.PARAMETER ApplyFormat
    Runs spotless:apply instead of spotless:check before compiling.

.PARAMETER FullVerify
    Also runs .\mvnw.cmd verify (integration tests with Testcontainers).

.PARAMETER SkipAiReview
    Skips invoking the 'agent' CLI and runs Maven verification gates only.

.EXAMPLE
    .\ai-specs\scripts\code_review.ps1
    .\ai-specs\scripts\code_review.ps1 -ApplyFormat -FullVerify
#>

[CmdletBinding()]
param(
    [switch]$ApplyFormat,
    [switch]$FullVerify,
    [switch]$SkipAiReview
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoRoot = (Resolve-Path (Join-Path $ScriptDir "..\..")).Path
$MvnwPath = Join-Path $RepoRoot "mvnw.cmd"

function Invoke-MavenStep {
    param(
        [string]$Label,
        [string[]]$Arguments
    )

    Write-Host "`n==> $Label" -ForegroundColor Cyan
    Push-Location $RepoRoot
    try {
        & $MvnwPath @Arguments
        if ($LASTEXITCODE -ne 0) {
            throw "Step failed: '$Label' (exit code: $LASTEXITCODE)."
        }
    }
    finally {
        Pop-Location
    }
}

Write-Host "Starting Java 25 / Maven verification and code review pipeline..." -ForegroundColor Green

# 1. Maven quality gates (when mvnw.cmd is present at repo root)
if (Test-Path $MvnwPath) {
    $spotlessGoal = if ($ApplyFormat) { "spotless:apply" } else { "spotless:check" }
    Invoke-MavenStep -Label "Formatting ($spotlessGoal) and test-compile" -Arguments @($spotlessGoal, "test-compile")
    Invoke-MavenStep -Label "Unit and architecture tests" -Arguments @("test")

    if ($FullVerify) {
        Invoke-MavenStep -Label "Full verification (including Testcontainers integration tests)" -Arguments @("verify")
    }
}
else {
    Write-Warning "'mvnw.cmd' not found at '$RepoRoot'. Skipping Maven verification steps."
}

# 2. Optional AI-assisted code review via 'agent' CLI
if ($SkipAiReview) {
    Write-Host "`nAI CLI review skipped (-SkipAiReview). Maven checks passed." -ForegroundColor Green
    exit 0
}

$agentCmd = Get-Command "agent" -ErrorAction SilentlyContinue
if (-not $agentCmd) {
    Write-Warning "'agent' CLI not found in PATH. Maven checks completed; skipping CLI review report."
    exit 0
}

$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$OutputFile = Join-Path $ScriptDir "review_$Timestamp.txt"

$Prompt = @"
Review the recent Java backend code changes against docs/backend-standards.md and provide feedback on:
- Hexagonal Architecture boundaries (zero Spring/JPA/Jackson imports in domain/)
- Java 25 idioms (records, sealed types, pattern matching, JSpecify null-safety, no Lombok @Data on JPA entities)
- Conditional Spring Boot 4.2+ and persistence best practices (FetchType.LAZY, MapStruct, Flyway migrations, RFC 7807 ProblemDetail)
- Security considerations, potential bugs, and test coverage (JUnit 5, AssertJ, Testcontainers, ArchUnit)

Provide specific, actionable improvement suggestions.
"@

Write-Host "`n==> Running 'agent' code review..." -ForegroundColor Cyan
Push-Location $RepoRoot
try {
    & agent -p --output-format text $Prompt | Out-File -FilePath $OutputFile -Encoding utf8
    if ($LASTEXITCODE -ne 0) {
        throw "'agent' exited with code $LASTEXITCODE."
    }
}
finally {
    Pop-Location
}

if ((Test-Path $OutputFile) -and ((Get-Item $OutputFile).Length -gt 0)) {
    Write-Host "Code review completed successfully." -ForegroundColor Green
    Write-Host "Report saved to: $OutputFile" -ForegroundColor Green
}
else {
    Write-Error "Code review failed: output file is empty."
    exit 1
}
