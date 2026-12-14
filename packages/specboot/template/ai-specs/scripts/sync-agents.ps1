<#
.SYNOPSIS
    Synchronizes skills, rules, and agent definitions from ai-specs/ and docs/ to Antigravity, GitHub Copilot, Cursor, and Claude on Windows 11.

.DESCRIPTION
    Keeps ai-specs/skills and docs/backend-standards.md as the single source of truth.
    Safe for Windows PowerShell 5.1, PowerShell 7, and OneDrive workspaces:
    - Uses [System.IO.Directory]::Delete($path, $false) first to unlink any Junction/Symlink
      at kernel level so Remove-Item -Recurse can NEVER traverse a junction and delete source files.

.PARAMETER CopyMode
    Copies files and folders instead of creating junctions/symlinks (recommended inside OneDrive folders).

.PARAMETER LegacyMigration
    Copies docs/templates/openspec-config-legacy-java25.yaml to openspec/config.yaml (backing up existing config.yaml to config.yaml.bak)
    and adds the legacy precedence note to .github/copilot-instructions.md.

.EXAMPLE
    .\ai-specs\scripts\sync-agents.ps1 -CopyMode
    .\ai-specs\scripts\sync-agents.ps1 -CopyMode -LegacyMigration
#>

[CmdletBinding()]
param(
    [switch]$CopyMode,
    [switch]$LegacyMigration
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoRoot = (Resolve-Path (Join-Path $ScriptDir "..\..")).Path
$CanonicalSkillsDir = Join-Path $RepoRoot "ai-specs\skills"

$SkillMirrors = @(
    (Join-Path $RepoRoot ".agent\skills"),
    (Join-Path $RepoRoot ".claude\skills"),
    (Join-Path $RepoRoot ".cursor\skills")
)

$FileMappings = @(
    @{
        Source = (Join-Path $RepoRoot "docs\backend-standards.md")
        Target = (Join-Path $RepoRoot ".agent\rules\backend-standards.md")
    },
    @{
        Source = (Join-Path $RepoRoot "ai-specs\agents\backend-developer.md")
        Target = (Join-Path $RepoRoot ".agent\workflows\backend-developer.md")
    },
    @{
        Source = (Join-Path $RepoRoot "ai-specs\agents\backend-developer.md")
        Target = (Join-Path $RepoRoot ".github\agents\backend-developer.agent.md")
    }
)

function Test-IsTrueLink {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return $false }
    $item = Get-Item -LiteralPath $Path -Force
    if (($null -ne $item.LinkType) -and ($item.LinkType -in @("Junction", "SymbolicLink"))) {
        return $true
    }
    return $false
}

function Remove-TargetDirectorySafely {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return }

    # Atomic kernel-level unlink:
    # - If $Path is a Junction/Symlink, Delete(path, false) removes ONLY the link (never touches target).
    # - If $Path is an empty real dir, it removes it.
    # - If $Path is a non-empty real dir, it throws IOException, proving it is NOT a junction.
    try {
        [System.IO.Directory]::Delete($Path, $false)
        return
    }
    catch [System.IO.IOException] {
        # Safe: confirmed non-empty real directory, not a junction.
        Remove-Item -LiteralPath $Path -Recurse -Force
    }
}

function Remove-TargetFileSafely {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return }
    [System.IO.File]::Delete($Path)
}

function Sync-DirectoryLink {
    param(
        [string]$Source,
        [string]$Target,
        [bool]$UseCopy
    )

    if (-not (Test-Path -LiteralPath $Source)) {
        Write-Warning "Canonical source missing, skipping: $Source"
        return "missing-source"
    }

    if ($UseCopy) {
        Remove-TargetDirectorySafely -Path $Target
        Copy-Item -LiteralPath $Source -Destination $Target -Recurse -Force
        return "copied"
    }

    if (Test-Path -LiteralPath $Target) {
        if (Test-IsTrueLink $Target) {
            $item = Get-Item -LiteralPath $Target -Force
            $currentTarget = ($item.Target | Select-Object -First 1)
            $resolvedCurrent = if ($currentTarget) { (Resolve-Path -LiteralPath $currentTarget -ErrorAction SilentlyContinue).Path } else { $null }
            if ($resolvedCurrent -eq $Source) {
                return "ok"
            }
            [System.IO.Directory]::Delete($Target, $false)
            New-Item -ItemType Junction -Path $Target -Target $Source | Out-Null
            return "fixed"
        }
        else {
            return "conflict"
        }
    }

    New-Item -ItemType Junction -Path $Target -Target $Source | Out-Null
    return "added"
}

function Sync-FileLink {
    param(
        [string]$Source,
        [string]$Target,
        [bool]$UseCopy
    )

    if (-not (Test-Path -LiteralPath $Source)) {
        Write-Warning "Source not found, skipping: $Source"
        return "missing-source"
    }

    $parent = Split-Path -Parent $Target
    if (-not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }

    if ($UseCopy) {
        Remove-TargetFileSafely -Path $Target
        Copy-Item -LiteralPath $Source -Destination $Target -Force
        return "copied"
    }

    if (Test-Path -LiteralPath $Target) {
        if (Test-IsTrueLink $Target) {
            Remove-TargetFileSafely -Path $Target
        }
        else {
            Write-Warning "Conflict: '$Target' is a real file (not a symlink). Leaving untouched."
            return "conflict"
        }
    }

    try {
        New-Item -ItemType SymbolicLink -Path $Target -Target $Source | Out-Null
        return "linked"
    }
    catch {
        Write-Warning "Unable to create SymbolicLink for '$Target' (enable Windows Developer Mode or pass -CopyMode). Falling back to copy..."
        Copy-Item -LiteralPath $Source -Destination $Target -Force
        return "copied-fallback"
    }
}

Write-Host "Synchronizing multi-agent configuration on Windows 11..." -ForegroundColor Green
Write-Host "Repository root: $RepoRoot"
Write-Host "Mode: $(if ($CopyMode) { 'Copy (-CopyMode)' } else { 'Junctions/Symlinks' })"

if ($RepoRoot -like "*OneDrive*" -and -not $CopyMode) {
    Write-Warning "OneDrive path detected. Recommend running with -CopyMode."
}

if (-not (Test-Path -LiteralPath $CanonicalSkillsDir)) {
    throw "Canonical skills directory not found: $CanonicalSkillsDir"
}

$CanonicalSkills = Get-ChildItem -LiteralPath $CanonicalSkillsDir -Directory | Where-Object {
    Test-Path -LiteralPath (Join-Path $_.FullName "SKILL.md")
}
$CanonicalNames = $CanonicalSkills | ForEach-Object { $_.Name }

Write-Host "`nCanonical skills detected: $($CanonicalSkills.Count)" -ForegroundColor Cyan

foreach ($mirror in $SkillMirrors) {
    if (-not (Test-Path -LiteralPath $mirror)) {
        New-Item -ItemType Directory -Path $mirror -Force | Out-Null
    }

    $stats = @{ added = 0; fixed = 0; copied = 0; removed = 0; conflict = 0; ok = 0; "missing-source" = 0 }

    foreach ($skill in $CanonicalSkills) {
        $targetPath = Join-Path $mirror $skill.Name
        $status = Sync-DirectoryLink -Source $skill.FullName -Target $targetPath -UseCopy:$CopyMode.IsPresent
        $stats[$status]++
        if ($status -eq "conflict") {
            Write-Warning "Conflict at '$targetPath': real directory exists. Not overwriting."
        }
    }

    if (-not $CopyMode) {
        $existingEntries = Get-ChildItem -LiteralPath $mirror -Force
        foreach ($entry in $existingEntries) {
            if (($entry.Name -notin $CanonicalNames) -and (Test-IsTrueLink $entry.FullName)) {
                $targetRef = ($entry.Target | Select-Object -First 1)
                if ($targetRef -and ($targetRef -like "*ai-specs\skills*")) {
                    [System.IO.Directory]::Delete($entry.FullName, $false)
                    $stats["removed"]++
                }
            }
        }
    }

    Write-Host "Mirror: $mirror -> added=$($stats.added), fixed=$($stats.fixed), copied=$($stats.copied), removed=$($stats.removed), conflicts=$($stats.conflict), ok=$($stats.ok)"
}

Write-Host "`nSynchronizing rules and agents (Antigravity / GitHub Copilot)..." -ForegroundColor Cyan
foreach ($map in $FileMappings) {
    $res = Sync-FileLink -Source $map.Source -Target $map.Target -UseCopy:$CopyMode.IsPresent
    Write-Host "  $($map.Target) -> $res"
}

if ($LegacyMigration) {
    Write-Host "`nApplying Legacy Java 25 migration OpenSpec config (-LegacyMigration)..." -ForegroundColor Cyan
    $legacyTemplate = Join-Path $RepoRoot "docs\templates\openspec-config-legacy-java25.yaml"
    if (-not (Test-Path -LiteralPath $legacyTemplate)) {
        Write-Warning "Legacy template not found: $legacyTemplate"
    }
    else {
        $openspecDir = Join-Path $RepoRoot "openspec"
        $openspecConfig = Join-Path $openspecDir "config.yaml"
        if (-not (Test-Path -LiteralPath $openspecDir)) {
            New-Item -ItemType Directory -Path $openspecDir -Force | Out-Null
        }
        if (Test-Path -LiteralPath $openspecConfig) {
            $backupPath = Join-Path $openspecDir "config.yaml.bak"
            Copy-Item -LiteralPath $openspecConfig -Destination $backupPath -Force
            Write-Host "  Backed up existing openspec\config.yaml -> openspec\config.yaml.bak"
        }
        Copy-Item -LiteralPath $legacyTemplate -Destination $openspecConfig -Force
        Write-Host "  Installed legacy template -> openspec\config.yaml"

        $copilotFile = Join-Path $RepoRoot ".github\copilot-instructions.md"
        if (Test-Path -LiteralPath $copilotFile) {
            $content = Get-Content -LiteralPath $copilotFile -Raw -Encoding UTF8
            if ($content -notmatch "openspec/config\.yaml takes precedence") {
                $note = "`n- **Legacy Migration Precedence:** For OpenSpec workflows and migration constraints, ``openspec/config.yaml`` takes precedence over generic greenfield rules in ``docs/backend-standards.md`` and ``docs/base-standards.md``.`n"
                Add-Content -LiteralPath $copilotFile -Value $note -Encoding UTF8
                Write-Host "  Updated .github\copilot-instructions.md with legacy precedence note"
            }
        }
    }
}

Write-Host "`nSynchronization completed." -ForegroundColor Green
