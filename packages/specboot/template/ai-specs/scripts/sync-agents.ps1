<#
.SYNOPSIS
    Synchronizes skills, rules, and agent definitions from ai-specs/ and docs/ to Antigravity, GitHub Copilot, Cursor, and Claude on Windows 11.

.DESCRIPTION
    Keeps ai-specs/skills and docs/backend-standards.md as the single source of truth.
    Uses Directory Junctions for skill folders (no admin rights required on Windows 11)
    and SymbolicLinks for individual files (with automatic copy fallback if Developer Mode is off).

.PARAMETER CopyMode
    Copies files and folders instead of creating junctions/symlinks.

.EXAMPLE
    .\ai-specs\scripts\sync-agents.ps1
    .\ai-specs\scripts\sync-agents.ps1 -CopyMode
#>

[CmdletBinding()]
param(
    [switch]$CopyMode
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

function Test-IsReparsePoint {
    param([string]$Path)
    if (-not (Test-Path $Path)) { return $false }
    $item = Get-Item -LiteralPath $Path -Force
    return [bool]($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint)
}

function Sync-DirectoryLink {
    param(
        [string]$Source,
        [string]$Target,
        [bool]$UseCopy
    )

    if ($UseCopy) {
        if (Test-IsReparsePoint $Target) {
            Remove-Item -LiteralPath $Target -Force
        }
        elseif (Test-Path $Target) {
            Remove-Item -LiteralPath $Target -Recurse -Force
        }
        Copy-Item -LiteralPath $Source -Destination $Target -Recurse -Force
        return "copied"
    }

    if (Test-Path $Target) {
        if (Test-IsReparsePoint $Target) {
            $item = Get-Item -LiteralPath $Target -Force
            $currentTarget = ($item.Target | Select-Object -First 1)
            if ($currentTarget -and ((Resolve-Path $currentTarget -ErrorAction SilentlyContinue).Path -eq $Source)) {
                return "ok"
            }
            Remove-Item -LiteralPath $Target -Force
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

    if (-not (Test-Path $Source)) {
        Write-Warning "Source not found, skipping: $Source"
        return "missing-source"
    }

    $parent = Split-Path -Parent $Target
    if (-not (Test-Path $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }

    if ($UseCopy) {
        Copy-Item -LiteralPath $Source -Destination $Target -Force
        return "copied"
    }

    if (Test-Path $Target) {
        if (Test-IsReparsePoint $Target) {
            Remove-Item -LiteralPath $Target -Force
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

if (-not (Test-Path $CanonicalSkillsDir)) {
    throw "Canonical skills directory not found: $CanonicalSkillsDir"
}

$CanonicalSkills = Get-ChildItem -LiteralPath $CanonicalSkillsDir -Directory | Where-Object {
    Test-Path (Join-Path $_.FullName "SKILL.md")
}
$CanonicalNames = $CanonicalSkills | ForEach-Object { $_.Name }

Write-Host "`nCanonical skills detected: $($CanonicalSkills.Count)" -ForegroundColor Cyan

foreach ($mirror in $SkillMirrors) {
    if (-not (Test-Path $mirror)) {
        New-Item -ItemType Directory -Path $mirror -Force | Out-Null
    }

    $stats = @{ added = 0; fixed = 0; copied = 0; removed = 0; conflict = 0; ok = 0 }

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
            if (($entry.Name -notin $CanonicalNames) -and (Test-IsReparsePoint $entry.FullName)) {
                $targetRef = ($entry.Target | Select-Object -First 1)
                if ($targetRef -and ($targetRef -like "*ai-specs\skills*")) {
                    Remove-Item -LiteralPath $entry.FullName -Force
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

Write-Host "`nSynchronization completed." -ForegroundColor Green
