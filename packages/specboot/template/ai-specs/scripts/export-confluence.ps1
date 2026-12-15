<#
.SYNOPSIS
    Exports Markdown documentation from docs/ into Confluence-ready Markdown and Word (.docx) files on Windows 11.

.DESCRIPTION
    Prepares project documentation for manual upload to a client-hosted Confluence instance:
    - Strips YAML frontmatter (--- ... ---) from Markdown files.
    - Prepends a traceability banner (Version/Branch, Git Commit, Export Date, Source Path).
    - Optionally renders ```mermaid code blocks into PNG images via mermaid-cli (mmdc) so they embed cleanly in Word/Confluence.
    - Outputs cleaned Markdown files to dist\confluence\md\ (for Confluence Cloud copy/paste).
    - Converts each document to .docx via Pandoc into dist\confluence\docx\ (for Confluence "Import Word Document").

.PARAMETER SourceDir
    Source directory containing Markdown files. Defaults to "docs" relative to repo root.

.PARAMETER OutputDir
    Output directory for exported artifacts. Defaults to "dist\confluence" relative to repo root.

.PARAMETER Version
    Optional release or document version label (e.g., "1.0.0"). Defaults to Git tag/branch.

.PARAMETER ReferenceDoc
    Optional path to a corporate .docx template for Pandoc styling (--reference-doc).

.PARAMETER IncludeSubdirs
    Also scan subdirectories inside SourceDir (excludes templates/ by default).

.PARAMETER SkipDocx
    Only generate cleaned Confluence-ready Markdown without invoking Pandoc.

.PARAMETER RenderMermaid
    Render ```mermaid blocks to PNG images using mmdc (@mermaid-js/mermaid-cli) if installed.

.EXAMPLE
    .\ai-specs\scripts\export-confluence.ps1
    .\ai-specs\scripts\export-confluence.ps1 -Version "1.2.0" -RenderMermaid
    .\ai-specs\scripts\export-confluence.ps1 -ReferenceDoc ".\docs\templates\corporate-style.docx"
#>

[CmdletBinding()]
param(
    [string]$SourceDir = "docs",
    [string]$OutputDir = "dist\confluence",
    [string]$Version = "",
    [string]$ReferenceDoc = "",
    [switch]$IncludeSubdirs,
    [switch]$SkipDocx,
    [switch]$RenderMermaid
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoRoot = (Resolve-Path -LiteralPath (Join-Path $ScriptDir "..\..")).Path

$ResolvedSource = if ([System.IO.Path]::IsPathRooted($SourceDir)) { $SourceDir } else { Join-Path $RepoRoot $SourceDir }
$ResolvedOutput = if ([System.IO.Path]::IsPathRooted($OutputDir)) { $OutputDir } else { Join-Path $RepoRoot $OutputDir }

if (-not (Test-Path -LiteralPath $ResolvedSource)) {
    throw "Source directory not found: $ResolvedSource"
}

$MdOutDir = Join-Path $ResolvedOutput "md"
$DocxOutDir = Join-Path $ResolvedOutput "docx"
$AssetsDir = Join-Path $ResolvedOutput "assets"

New-Item -ItemType Directory -Path $MdOutDir -Force | Out-Null
New-Item -ItemType Directory -Path $DocxOutDir -Force | Out-Null
if ($RenderMermaid) {
    New-Item -ItemType Directory -Path $AssetsDir -Force | Out-Null
}

# Gather Git metadata safely
$GitBranch = "unknown"
$GitCommit = "uncommitted"
$gitCmd = Get-Command "git" -ErrorAction SilentlyContinue
if ($gitCmd) {
    Push-Location $RepoRoot
    try {
        $branchOut = & git rev-parse --abbrev-ref HEAD 2>$null
        if ($LASTEXITCODE -eq 0 -and $branchOut) { $GitBranch = $branchOut.Trim() }
        $commitOut = & git rev-parse --short HEAD 2>$null
        if ($LASTEXITCODE -eq 0 -and $commitOut) { $GitCommit = $commitOut.Trim() }
    }
    finally {
        Pop-Location
    }
}

$DocVersion = if ([string]::IsNullOrWhiteSpace($Version)) { $GitBranch } else { $Version }
$ExportDate = Get-Date -Format "yyyy-MM-dd"

# Check optional tools
$pandocCmd = Get-Command "pandoc" -ErrorAction SilentlyContinue
if (-not $SkipDocx -and -not $pandocCmd) {
    Write-Warning "Pandoc not found in PATH. Cleaned Markdown will be exported, but .docx conversion will be skipped."
    Write-Warning "Install Pandoc on Windows 11 with: winget install JohnMacFarlane.Pandoc"
    $SkipDocx = $true
}

$mmdcCmd = $null
if ($RenderMermaid) {
    $mmdcCmd = Get-Command "mmdc" -ErrorAction SilentlyContinue
    if (-not $mmdcCmd) {
        Write-Warning "mermaid-cli (mmdc) not found in PATH. Mermaid blocks will remain as code blocks."
        Write-Warning "Install with: npm install -g @mermaid-js/mermaid-cli"
    }
}

$ResolvedRefDoc = ""
if (-not [string]::IsNullOrWhiteSpace($ReferenceDoc)) {
    $ResolvedRefDoc = if ([System.IO.Path]::IsPathRooted($ReferenceDoc)) { $ReferenceDoc } else { Join-Path $RepoRoot $ReferenceDoc }
    if (-not (Test-Path -LiteralPath $ResolvedRefDoc)) {
        throw "Reference .docx template not found: $ResolvedRefDoc"
    }
}

function Remove-YamlFrontmatter {
    param([string]$Text)
    # Strip leading YAML frontmatter delimited by --- at the very start of the file
    $pattern = '(?s)\A---\r?\n.*?\r?\n---\r?\n*'
    return [System.Text.RegularExpressions.Regex]::Replace($Text, $pattern, "")
}

function Convert-MermaidBlocks {
    param(
        [string]$Text,
        [string]$BaseName,
        [string]$AssetsOutDir,
        [bool]$CanRender
    )

    $pattern = '(?ms)```mermaid\r?\n(.*?)\r?\n```'
    $matchesFound = [System.Text.RegularExpressions.Regex]::Matches($Text, $pattern)
    if ($matchesFound.Count -eq 0) {
        return @{ Text = $Text; MermaidCount = 0; RenderedCount = 0 }
    }

    if (-not $CanRender) {
        return @{ Text = $Text; MermaidCount = $matchesFound.Count; RenderedCount = 0 }
    }

    $index = 0
    $rendered = 0
    $evaluator = [System.Text.RegularExpressions.MatchEvaluator]{
        param($m)
        $script:idxLocal++
        $mmdCode = $m.Groups[1].Value
        $mmdFile = Join-Path $AssetsOutDir ("{0}-diagram-{1}.mmd" -f $BaseName, $script:idxLocal)
        $pngFile = Join-Path $AssetsOutDir ("{0}-diagram-{1}.png" -f $BaseName, $script:idxLocal)

        [System.IO.File]::WriteAllText($mmdFile, $mmdCode, (New-Object System.Text.UTF8Encoding($false)))
        & mmdc -i $mmdFile -o $pngFile -b white 2>$null
        if ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $pngFile)) {
            $script:renderedLocal++
            $relPng = "../assets/" + [System.IO.Path]::GetFileName($pngFile)
            return "![Diagram $script:idxLocal]($relPng)"
        }
        return $m.Value
    }

    $script:idxLocal = 0
    $script:renderedLocal = 0
    $newText = [System.Text.RegularExpressions.Regex]::Replace($Text, $pattern, $evaluator)
    return @{ Text = $newText; MermaidCount = $matchesFound.Count; RenderedCount = $script:renderedLocal }
}

# Collect Markdown files
if ($IncludeSubdirs) {
    $mdFiles = Get-ChildItem -LiteralPath $ResolvedSource -Filter "*.md" -File -Recurse | Where-Object {
        $_.FullName -notlike "*\templates\*"
    }
}
else {
    $mdFiles = Get-ChildItem -LiteralPath $ResolvedSource -Filter "*.md" -File
}

if (-not $mdFiles -or @($mdFiles).Count -eq 0) {
    Write-Warning "No Markdown (.md) files found in '$ResolvedSource'."
    exit 0
}

Write-Host "Exporting documentation for manual Confluence upload..." -ForegroundColor Green
Write-Host "  Source:  $ResolvedSource"
Write-Host "  Output:  $ResolvedOutput"
Write-Host "  Version: $DocVersion (commit: $GitCommit, date: $ExportDate)"
Write-Host ""

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$exportedCount = 0
$docxCount = 0
$mermaidWarnings = New-Object System.Collections.Generic.List[string]

foreach ($file in $mdFiles) {
    $relSource = $file.FullName.Substring($RepoRoot.Length).TrimStart('\', '/').Replace('\', '/')
    $baseName = [System.IO.Path]::GetFileNameWithoutExtension($file.Name)

    $rawContent = [System.IO.File]::ReadAllText($file.FullName, [System.Text.Encoding]::UTF8)
    $cleanContent = Remove-YamlFrontmatter -Text $rawContent

    $mermaidResult = Convert-MermaidBlocks -Text $cleanContent -BaseName $baseName -AssetsOutDir $AssetsDir -CanRender:($null -ne $mmdcCmd)
    $cleanContent = $mermaidResult.Text

    if ($mermaidResult.MermaidCount -gt 0 -and $mermaidResult.RenderedCount -lt $mermaidResult.MermaidCount) {
        $mermaidWarnings.Add("$relSource ($($mermaidResult.MermaidCount) mermaid diagram(s) not pre-rendered)")
    }

    $banner = @"
> **Document Control** | **Version:** ``$DocVersion`` | **Date:** ``$ExportDate`` | **Git Commit:** ``$GitCommit`` | **Source:** ``$relSource``
> *Note: Maintained as Docs-as-Code in Git. Please request updates through the repository rather than editing directly in Confluence.*

---

"@

    $finalMarkdown = $banner + $cleanContent.TrimStart()
    $outMdPath = Join-Path $MdOutDir $file.Name
    [System.IO.File]::WriteAllText($outMdPath, $finalMarkdown, $utf8NoBom)
    $exportedCount++

    if (-not $SkipDocx) {
        $outDocxPath = Join-Path $DocxOutDir ("{0}.docx" -f $baseName)
        $pandocArgs = @(
            $outMdPath,
            "-f", "gfm",
            "-t", "docx",
            "-o", $outDocxPath,
            "--resource-path=$MdOutDir;$AssetsDir"
        )
        if (-not [string]::IsNullOrWhiteSpace($ResolvedRefDoc)) {
            $pandocArgs += "--reference-doc=$ResolvedRefDoc"
        }

        & pandoc @pandocArgs
        if ($LASTEXITCODE -ne 0) {
            throw "Pandoc failed converting '$($file.Name)' (exit code: $LASTEXITCODE)."
        }
        $docxCount++
        Write-Host "  [OK] $($file.Name) -> md + docx"
    }
    else {
        Write-Host "  [OK] $($file.Name) -> md"
    }
}

Write-Host ""
Write-Host "Export completed: $exportedCount Markdown file(s), $docxCount Word (.docx) file(s)." -ForegroundColor Green
Write-Host "  Cleaned Markdown: $MdOutDir"
if ($docxCount -gt 0) {
    Write-Host "  Confluence DOCX:  $DocxOutDir"
}

if ($mermaidWarnings.Count -gt 0) {
    Write-Host ""
    Write-Warning "Files with unrendered Mermaid diagrams (Confluence needs a Mermaid plugin, or re-run with -RenderMermaid and mmdc installed):"
    foreach ($w in $mermaidWarnings) {
        Write-Warning "  - $w"
    }
}
