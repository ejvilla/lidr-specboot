<#
.SYNOPSIS
    Interactive initializer for LIDR Specboot (Modern Java 25 Edition) on Windows 11.

.DESCRIPTION
    Place this script at the root of the lidr-specboot2 repository and invoke it by path
    from any target project directory (or pass -TargetPath). Provides an interactive menu
    to configure and initialize Greenfield Java 25 or Legacy Java Migration projects,
    handling Windows 11, PowerShell 5.1/7, and OneDrive workspaces safely.

.PARAMETER TargetPath
    Target project directory to initialize. Defaults to the current working directory.

.EXAMPLE
    cd C:\dev\my-java-app
    & "C:\path\to\lidr-specboot2\init-project.ps1"

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File "C:\path\to\lidr-specboot2\init-project.ps1" -TargetPath "C:\dev\my-legacy-app"
#>

[CmdletBinding()]
param(
    [string]$TargetPath = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$SpecbootRoot = $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($SpecbootRoot)) {
    $SpecbootRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
}
$InitJsPath = Join-Path $SpecbootRoot "packages\specboot\bin\init.js"

if (-not (Test-Path -LiteralPath $InitJsPath)) {
    throw "Specboot installer not found at '$InitJsPath'. Ensure init-project.ps1 is in the lidr-specboot2 root directory."
}

$ResolvedTarget = if ([string]::IsNullOrWhiteSpace($TargetPath)) {
    (Get-Location).Path
}
else {
    $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($TargetPath)
}

function Test-IsOneDrivePath {
    param([string]$Path)
    return ($Path -like "*OneDrive*")
}

function Add-GitIgnoreEntries {
    param(
        [string]$ProjectRoot,
        [string[]]$Entries
    )

    $gitIgnorePath = Join-Path $ProjectRoot ".gitignore"
    $existingLines = @()
    if (Test-Path -LiteralPath $gitIgnorePath) {
        $existingLines = Get-Content -LiteralPath $gitIgnorePath -Encoding UTF8
    }

    $toAdd = New-Object System.Collections.Generic.List[string]
    foreach ($entry in $Entries) {
        if ($existingLines -notcontains $entry) {
            $toAdd.Add($entry)
        }
    }

    if ($toAdd.Count -gt 0) {
        $headerNeeded = ($existingLines.Count -gt 0)
        $block = ""
        if ($headerNeeded) { $block += "`n" }
        $block += "# Specboot / Confluence export & local mirrors`n"
        $block += ($toAdd -join "`n") + "`n"
        Add-Content -LiteralPath $gitIgnorePath -Value $block -Encoding UTF8 -NoNewline
        Write-Host "  [+] Updated .gitignore with: $($toAdd -join ', ')" -ForegroundColor Green
    }
    else {
        Write-Host "  [=] .gitignore already contains all required entries." -ForegroundColor DarkGray
    }
}

# Default interactive state
$State = [ordered]@{
    TargetDir     = $ResolvedTarget
    Mode          = "greenfield"   # "greenfield" | "legacy"
    RunOpenSpec   = $true
    UseCopyMode   = (Test-IsOneDrivePath $ResolvedTarget)
    CopyBasePom   = $true
    GenMvnWrapper = $true
    UpdateIgnore      = $true
    InstallMermaidCli = $true
    RunVerify         = $false
}

function Show-Menu {
    Clear-Host
    $isOneDrive = Test-IsOneDrivePath $State.TargetDir
    $modeLabel = if ($State.Mode -eq "legacy") {
        "Legacy Java Migration (--legacy + openspec/config.yaml)"
    } else {
        "Greenfield Java 25 LTS (Hexagonal Architecture)"
    }
    $syncLabel = if ($State.UseCopyMode) {
        "CopyMode (-CopyMode, recommended for OneDrive)"
    } else {
        "Junctions / Symlinks (standard local drive)"
    }

    Write-Host "==================================================================" -ForegroundColor Cyan
    Write-Host "   LIDR Specboot — Modern Java 25 Project Initializer (Windows)" -ForegroundColor Cyan
    Write-Host "==================================================================" -ForegroundColor Cyan
    Write-Host "  Specboot Root : $SpecbootRoot"
    Write-Host "  Target Project: $($State.TargetDir)" -NoNewline
    if ($isOneDrive) {
        Write-Host "  [OneDrive detected]" -ForegroundColor Yellow
    } else {
        Write-Host ""
    }
    Write-Host "------------------------------------------------------------------" -ForegroundColor DarkGray
    Write-Host "  Configuration Options (type number to toggle/edit):" -ForegroundColor White
    Write-Host ""
    Write-Host ("    [1] Target Directory    : {0}" -f $State.TargetDir)
    Write-Host ("    [2] Project Mode        : {0}" -f $modeLabel) -ForegroundColor $(if ($State.Mode -eq "legacy") { "Yellow" } else { "Green" })
    Write-Host ("    [3] Run openspec init   : {0}" -f $(if ($State.RunOpenSpec) { "Yes" } else { "No" }))
    Write-Host ("    [4] Agent Sync Mode     : {0}" -f $syncLabel)
    Write-Host ("    [5] Copy base pom.xml   : {0}" -f $(if ($State.CopyBasePom) { "Yes (only if pom.xml does not exist)" } else { "No" }))
    Write-Host ("    [6] Generate mvnw.cmd   : {0}" -f $(if ($State.GenMvnWrapper) { "Yes (mvn wrapper:wrapper)" } else { "No" }))
    Write-Host ("    [7] Update .gitignore   : {0}" -f $(if ($State.UpdateIgnore) { "Yes (dist/ + copy-mode mirrors)" } else { "No" }))
    Write-Host ("    [8] Initial Maven Check : {0}" -f $(if ($State.RunVerify) { "Yes (code_review.ps1 -ApplyFormat -SkipAiReview)" } else { "No" }))
    Write-Host ("    [9] Install mermaid-cli : {0}" -f $(if ($State.InstallMermaidCli) { "Yes (npm install -g @mermaid-js/mermaid-cli if missing)" } else { "No" }))
    Write-Host ""
    Write-Host "------------------------------------------------------------------" -ForegroundColor DarkGray
    Write-Host "  Quick Presets & Actions:" -ForegroundColor White
    Write-Host "    [G] Preset: Greenfield Java 25 (recommended)"
    Write-Host "    [L] Preset: Legacy Java Migration (recommended)"
    Write-Host "    [R] Run Initialization" -ForegroundColor Green
    Write-Host "    [Q] Quit" -ForegroundColor Red
    Write-Host "==================================================================" -ForegroundColor Cyan
}

function Invoke-Initialization {
    Write-Host ""
    Write-Host "Starting Specboot initialization..." -ForegroundColor Green

    # 0. Verify Node.js
    if (-not (Get-Command "node" -ErrorAction SilentlyContinue)) {
        throw "Node.js is required to run Specboot (init.js) and OpenSpec. Install Node.js 20.19+ and try again."
    }

    # 1. Ensure target directory exists
    $target = $State.TargetDir
    if (-not (Test-Path -LiteralPath $target)) {
        $create = Read-Host "Target directory '$target' does not exist. Create it? (Y/n)"
        if ($create -match "^[Nn]") {
            Write-Host "Aborted by user." -ForegroundColor Yellow
            return
        }
        New-Item -ItemType Directory -Path $target -Force | Out-Null
    }
    $target = (Resolve-Path -LiteralPath $target).Path

    Push-Location -LiteralPath $target
    try {
        # 2. Optional openspec init
        if ($State.RunOpenSpec) {
            Write-Host "`n[Step 1] Checking OpenSpec..." -ForegroundColor Cyan
            $openspecCmd = Get-Command "openspec" -ErrorAction SilentlyContinue
            if (-not $openspecCmd) {
                Write-Warning "OpenSpec CLI not found in PATH. Install with: npm install -g @fission-ai/openspec@latest"
            }
            elseif (Test-Path -LiteralPath (Join-Path $target "openspec")) {
                Write-Host "  [=] openspec/ directory already exists. Skipping openspec init." -ForegroundColor DarkGray
            }
            else {
                & openspec init
            }
        }

        # 3. Run packages/specboot/bin/init.js
        Write-Host "`n[Step 2] Running Specboot CLI installer..." -ForegroundColor Cyan
        $initArgs = @($InitJsPath, $target)
        if ($State.Mode -eq "legacy") {
            $initArgs += "--legacy"
        }
        & node @initArgs
        if ($LASTEXITCODE -ne 0) {
            throw "Specboot init.js failed with exit code $LASTEXITCODE."
        }

        # 4. Unblock PowerShell scripts and run sync-agents.ps1
        Write-Host "`n[Step 3] Synchronizing multi-agent configuration (Antigravity, Copilot, Cursor, Claude)..." -ForegroundColor Cyan
        $scriptsDir = Join-Path $target "ai-specs\scripts"
        if (Test-Path -LiteralPath $scriptsDir) {
            Get-ChildItem -LiteralPath $scriptsDir -Filter "*.ps1" -File | ForEach-Object {
                Unblock-File -LiteralPath $_.FullName -ErrorAction SilentlyContinue
            }
        }

        $syncScript = Join-Path $scriptsDir "sync-agents.ps1"
        if (Test-Path -LiteralPath $syncScript) {
            $syncParams = @{}
            if ($State.UseCopyMode) { $syncParams["CopyMode"] = $true }
            if ($State.Mode -eq "legacy") { $syncParams["LegacyMigration"] = $true }
            & $syncScript @syncParams
        }
        else {
            Write-Warning "sync-agents.ps1 not found at '$syncScript'."
        }

        # 5. Optional base pom.xml (Greenfield only if missing)
        if ($State.CopyBasePom) {
            Write-Host "`n[Step 4] Checking Maven pom.xml..." -ForegroundColor Cyan
            $targetPom = Join-Path $target "pom.xml"
            $templatePom = Join-Path $target "docs\templates\pom.xml"
            if (Test-Path -LiteralPath $targetPom) {
                Write-Host "  [=] pom.xml already exists. Leaving untouched." -ForegroundColor DarkGray
            }
            elseif (Test-Path -LiteralPath $templatePom) {
                Copy-Item -LiteralPath $templatePom -Destination $targetPom
                Write-Host "  [+] Copied baseline Java 25 pom.xml to project root." -ForegroundColor Green
            }
            else {
                Write-Warning "Template pom.xml not found at '$templatePom'."
            }
        }

        # 6. Optional Maven Wrapper
        if ($State.GenMvnWrapper) {
            Write-Host "`n[Step 5] Checking Maven Wrapper (mvnw.cmd)..." -ForegroundColor Cyan
            $mvnwCmd = Join-Path $target "mvnw.cmd"
            $targetPom = Join-Path $target "pom.xml"
            if (Test-Path -LiteralPath $mvnwCmd) {
                Write-Host "  [=] mvnw.cmd already exists. Skipping." -ForegroundColor DarkGray
            }
            elseif (-not (Test-Path -LiteralPath $targetPom)) {
                Write-Warning "No pom.xml found in '$target'. Skipping mvn wrapper:wrapper."
            }
            elseif (-not (Get-Command "mvn" -ErrorAction SilentlyContinue)) {
                Write-Warning "Apache Maven ('mvn') not found in PATH. Install Maven or generate wrapper manually."
            }
            else {
                & mvn wrapper:wrapper
            }
        }

        # 7. Optional .gitignore update
        if ($State.UpdateIgnore) {
            Write-Host "`n[Step 6] Updating .gitignore..." -ForegroundColor Cyan
            $ignoreEntries = @("dist/")
            if ($State.UseCopyMode) {
                $ignoreEntries += @(".agent/skills/", ".claude/skills/", ".cursor/skills/")
            }
            Add-GitIgnoreEntries -ProjectRoot $target -Entries $ignoreEntries
        }

        # 8. Optional mermaid-cli installation (for SVG diagram rendering in /export-confluence)
        if ($State.InstallMermaidCli) {
            Write-Host "`n[Step 7] Checking mermaid-cli (mmdc for SVG diagrams)..." -ForegroundColor Cyan
            if (Get-Command "mmdc" -ErrorAction SilentlyContinue) {
                Write-Host "  [=] mermaid-cli (mmdc) is already installed. Skipping." -ForegroundColor DarkGray
            }
            elseif (-not (Get-Command "npm" -ErrorAction SilentlyContinue)) {
                Write-Warning "npm not found in PATH. Cannot install @mermaid-js/mermaid-cli automatically."
            }
            else {
                Write-Host "  [~] Installing @mermaid-js/mermaid-cli globally..." -ForegroundColor Yellow
                & npm install -g @mermaid-js/mermaid-cli
                if ($LASTEXITCODE -eq 0) {
                    Write-Host "  [+] Installed @mermaid-js/mermaid-cli globally (mmdc ready for SVG export)." -ForegroundColor Green
                }
                else {
                    Write-Warning "Failed to install @mermaid-js/mermaid-cli (exit code $LASTEXITCODE). Install manually later with: npm install -g @mermaid-js/mermaid-cli"
                }
            }
        }

        # 9. Optional initial verification
        if ($State.RunVerify) {
            Write-Host "`n[Step 8] Running initial Maven verification..." -ForegroundColor Cyan
            $reviewScript = Join-Path $target "ai-specs\scripts\code_review.ps1"
            if (Test-Path -LiteralPath $reviewScript) {
                & $reviewScript -ApplyFormat -SkipAiReview
            }
            else {
                Write-Warning "code_review.ps1 not found at '$reviewScript'."
            }
        }

        Write-Host ""
        Write-Host "==================================================================" -ForegroundColor Green
        Write-Host "  Initialization completed for: $target" -ForegroundColor Green
        Write-Host "==================================================================" -ForegroundColor Green
        if ($State.Mode -eq "legacy") {
            Write-Host "  Next step (Legacy Migration):" -ForegroundColor Yellow
            Write-Host "    Open this repo in Antigravity or GitHub Copilot and run the"
            Write-Host "    'setup-legacy-migration' skill to customize openspec/config.yaml."
        }
        else {
            Write-Host "  Next step (Greenfield Java 25):" -ForegroundColor Cyan
            Write-Host "    1. Customize groupId/artifactId in pom.xml (uncomment Spring Boot 4.2+ if needed)."
            Write-Host "    2. Start your first feature with /enrich-us -> /ff -> /apply."
        }
        Write-Host "    3. Export docs for manual Confluence upload anytime with /export-confluence."
        Write-Host ""
    }
    finally {
        Pop-Location
    }
}

# Interactive Menu Loop
while ($true) {
    Show-Menu
    $choice = (Read-Host "Select an option").Trim().ToUpperInvariant()

    switch ($choice) {
        "1" {
            $newPath = (Read-Host "Enter target project path (leave blank to keep current)").Trim()
            if (-not [string]::IsNullOrWhiteSpace($newPath)) {
                $State.TargetDir = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($newPath)
                if (Test-IsOneDrivePath $State.TargetDir) {
                    $State.UseCopyMode = $true
                }
            }
        }
        "2" {
            if ($State.Mode -eq "greenfield") {
                $State.Mode = "legacy"
                $State.CopyBasePom = $false
            }
            else {
                $State.Mode = "greenfield"
                $State.CopyBasePom = $true
            }
        }
        "3" { $State.RunOpenSpec = -not $State.RunOpenSpec }
        "4" { $State.UseCopyMode = -not $State.UseCopyMode }
        "5" { $State.CopyBasePom = -not $State.CopyBasePom }
        "6" { $State.GenMvnWrapper = -not $State.GenMvnWrapper }
        "7" { $State.UpdateIgnore = -not $State.UpdateIgnore }
        "8" { $State.RunVerify = -not $State.RunVerify }
        "9" { $State.InstallMermaidCli = -not $State.InstallMermaidCli }
        "G" {
            $State.Mode = "greenfield"
            $State.RunOpenSpec = $true
            $State.UseCopyMode = (Test-IsOneDrivePath $State.TargetDir)
            $State.CopyBasePom = $true
            $State.GenMvnWrapper = $true
            $State.UpdateIgnore = $true
            $State.InstallMermaidCli = $true
            $State.RunVerify = $false
        }
        "L" {
            $State.Mode = "legacy"
            $State.RunOpenSpec = $true
            $State.UseCopyMode = (Test-IsOneDrivePath $State.TargetDir)
            $State.CopyBasePom = $false
            $State.GenMvnWrapper = $true
            $State.UpdateIgnore = $true
            $State.InstallMermaidCli = $true
            $State.RunVerify = $false
        }
        "R" {
            Invoke-Initialization
            break
        }
        "Q" {
            Write-Host "Exiting without changes." -ForegroundColor Yellow
            exit 0
        }
        default {
            Write-Host "Invalid option '$choice'. Press Enter to continue..." -ForegroundColor Red
            Read-Host | Out-Null
        }
    }

    if ($choice -eq "R") {
        break
    }
}
