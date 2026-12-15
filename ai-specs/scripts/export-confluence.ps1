<#
.SYNOPSIS
    Exports Markdown documentation from docs/ into Confluence-ready Markdown, vector SVG diagrams, and Word (.docx) files on Windows 11.

.DESCRIPTION
    Prepares project documentation for manual upload to a client-hosted Confluence instance:
    - Recursively scans docs/ (excluding templates/) by default, or top-level only with -TopLevelOnly.
    - Strips YAML frontmatter (--- ... ---) from Markdown files.
    - Prepends a Git traceability banner (Version/Branch, Git Commit, Export Date, Source Path).
    - Renders ```mermaid code blocks into crisp vector SVG files (default) via mermaid-cli (mmdc.cmd)
      into dist\confluence\assets\ so they embed cleanly in Word (.docx) and Confluence Cloud.
    - Automatically resolves mmdc.cmd (including %APPDATA%\npm) to bypass PowerShell mmdc.ps1 ExecutionPolicy blocks,
      and falls back to local Microsoft Edge or Google Chrome (PUPPETEER_EXECUTABLE_PATH) if bundled Chromium is missing.
    - If rsvg-convert/inkscape is not installed on Windows 11, generates a temporary high-DPI PNG fallback
      exclusively for Pandoc .docx embedding while preserving vector .svg files in dist\confluence\assets\.

.PARAMETER SourceDir
    Source directory containing Markdown files. Defaults to "docs" relative to repo root.

.PARAMETER OutputDir
    Output directory for exported artifacts. Defaults to "dist\confluence" relative to repo root.

.PARAMETER Version
    Optional release or document version label (e.g., "1.0.0"). Defaults to Git tag/branch.

.PARAMETER ReferenceDoc
    Optional path to a corporate .docx template for Pandoc styling (--reference-doc).

.PARAMETER DiagramFormat
    Output image format for rendered Mermaid diagrams ("svg" or "png"). Defaults to "svg".

.PARAMETER TopLevelOnly
    Only scan top-level Markdown files in SourceDir instead of scanning subdirectories recursively.

.PARAMETER IncludeSubdirs
    Accepted for backward compatibility (recursive scanning is now enabled by default unless -TopLevelOnly is set).

.PARAMETER SkipDocx
    Only generate cleaned Confluence-ready Markdown (and SVG diagrams) without invoking Pandoc.

.PARAMETER RenderMermaid
    Explicitly require Mermaid diagram rendering (enabled automatically whenever mmdc is found unless -SkipMermaid is set).

.PARAMETER SkipMermaid
    Skip Mermaid diagram rendering and leave ```mermaid blocks untouched.

.EXAMPLE
    .\ai-specs\scripts\export-confluence.ps1
    .\ai-specs\scripts\export-confluence.ps1 -Version "1.2.0"
    powershell -ExecutionPolicy Bypass -File .\ai-specs\scripts\export-confluence.ps1 -Version "1.2.0"
    .\ai-specs\scripts\export-confluence.ps1 -ReferenceDoc ".\docs\templates\corporate-style.docx"
#>

[CmdletBinding()]
param(
    [string]$SourceDir = "docs",
    [string]$OutputDir = "dist\confluence",
    [string]$Version = "",
    [string]$ReferenceDoc = "",
    [ValidateSet("svg", "png")]
    [string]$DiagramFormat = "svg",
    [switch]$TopLevelOnly,
    [switch]$IncludeSubdirs,
    [switch]$SkipDocx,
    [switch]$RenderMermaid,
    [switch]$SkipMermaid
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

# Gather Git metadata safely
$GitBranch = "unknown"
$GitCommit = "uncommitted"
$gitCmd = Get-Command "git" -ErrorAction SilentlyContinue
if ($gitCmd) {
    Push-Location $RepoRoot
    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        $branchOut = & git rev-parse --abbrev-ref HEAD 2>$null
        if ($LASTEXITCODE -eq 0 -and $branchOut) { $GitBranch = ($branchOut | Select-Object -First 1).Trim() }
        $commitOut = & git rev-parse --short HEAD 2>$null
        if ($LASTEXITCODE -eq 0 -and $commitOut) { $GitCommit = ($commitOut | Select-Object -First 1).Trim() }
    }
    finally {
        $ErrorActionPreference = $prevEap
        Pop-Location
    }
}

$DocVersion = if ([string]::IsNullOrWhiteSpace($Version)) { $GitBranch } else { $Version }
$ExportDate = Get-Date -Format "yyyy-MM-dd"
$FmtLower = $DiagramFormat.ToLowerInvariant()

function Resolve-MmdcExecutable {
    # 1. Prefer mmdc.cmd on Windows so PowerShell ExecutionPolicy never blocks mmdc.ps1
    $cmdShim = Get-Command "mmdc.cmd" -ErrorAction SilentlyContinue
    if ($cmdShim -and (Test-Path -LiteralPath $cmdShim.Source)) {
        return $cmdShim.Source
    }

    # 2. Check standard npm global installation folders even if IDE terminal PATH is stale
    $candidatePaths = New-Object System.Collections.Generic.List[string]
    if (-not [string]::IsNullOrWhiteSpace($env:APPDATA)) {
        $candidatePaths.Add((Join-Path $env:APPDATA "npm\mmdc.cmd"))
    }
    if (-not [string]::IsNullOrWhiteSpace($env:NVM_SYMLINK)) {
        $candidatePaths.Add((Join-Path $env:NVM_SYMLINK "mmdc.cmd"))
    }
    if (-not [string]::IsNullOrWhiteSpace($env:ProgramFiles)) {
        $candidatePaths.Add((Join-Path $env:ProgramFiles "nodejs\mmdc.cmd"))
    }

    $npmCmd = Get-Command "npm.cmd" -ErrorAction SilentlyContinue
    if (-not $npmCmd) {
        $npmCmd = Get-Command "npm" -ErrorAction SilentlyContinue
    }
    if ($npmCmd) {
        $prevEap = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        try {
            $npmPrefix = & $npmCmd.Source prefix -g 2>$null
            if ($LASTEXITCODE -eq 0 -and -not [string]::IsNullOrWhiteSpace($npmPrefix)) {
                $candidatePaths.Add((Join-Path ($npmPrefix | Select-Object -First 1).Trim() "mmdc.cmd"))
            }
        }
        finally {
            $ErrorActionPreference = $prevEap
        }
    }

    foreach ($candidate in $candidatePaths) {
        if (Test-Path -LiteralPath $candidate) {
            return $candidate
        }
    }

    # 3. Fallback to generic mmdc (Unix binary or .ps1 shim)
    $genericCmd = Get-Command "mmdc" -ErrorAction SilentlyContinue
    if ($genericCmd -and (Test-Path -LiteralPath $genericCmd.Source)) {
        if ($genericCmd.Source -like "*.ps1") {
            $siblingCmd = [System.IO.Path]::ChangeExtension($genericCmd.Source, ".cmd")
            if (Test-Path -LiteralPath $siblingCmd) {
                return $siblingCmd
            }
        }
        return $genericCmd.Source
    }

    return $null
}

function Find-ChromiumBrowser {
    $candidates = @(
        "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
        "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe",
        "$env:LOCALAPPDATA\Microsoft\Edge\Application\msedge.exe",
        "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
        "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
        "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe"
    )
    foreach ($path in $candidates) {
        if (-not [string]::IsNullOrWhiteSpace($path) -and (Test-Path -LiteralPath $path)) {
            return $path
        }
    }
    return $null
}

function Invoke-MmdcRender {
    param(
        [string]$MmdcPath,
        [string]$InputMmd,
        [string]$OutputImg,
        [int]$Scale = 1
    )

    $argsList = @("-i", $InputMmd, "-o", $OutputImg, "-b", "white")
    if ($Scale -gt 1) {
        $argsList += @("-s", "$Scale")
    }

    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        if ($MmdcPath -like "*.ps1") {
            $outputLines = & powershell -NoProfile -ExecutionPolicy Bypass -File $MmdcPath @argsList 2>&1
        }
        else {
            $outputLines = & $MmdcPath @argsList 2>&1
        }
        $exitCode = $LASTEXITCODE

        if ($exitCode -eq 0 -and (Test-Path -LiteralPath $OutputImg)) {
            return @{ Success = $true; Error = "" }
        }

        # Retry automatically with local Edge/Chrome if Puppeteer's bundled Chromium failed/was blocked
        if ([string]::IsNullOrWhiteSpace($env:PUPPETEER_EXECUTABLE_PATH)) {
            $browserPath = Find-ChromiumBrowser
            if ($browserPath) {
                $prevPuppeteer = $env:PUPPETEER_EXECUTABLE_PATH
                $env:PUPPETEER_EXECUTABLE_PATH = $browserPath
                try {
                    if ($MmdcPath -like "*.ps1") {
                        $retryLines = & powershell -NoProfile -ExecutionPolicy Bypass -File $MmdcPath @argsList 2>&1
                    }
                    else {
                        $retryLines = & $MmdcPath @argsList 2>&1
                    }
                    $retryCode = $LASTEXITCODE
                    if ($retryCode -eq 0 -and (Test-Path -LiteralPath $OutputImg)) {
                        return @{ Success = $true; Error = "" }
                    }
                    $outputLines = $retryLines
                }
                finally {
                    $env:PUPPETEER_EXECUTABLE_PATH = $prevPuppeteer
                }
            }
        }

        $errText = ($outputLines | ForEach-Object { $_.ToString() }) -join "`n"
        return @{ Success = $false; Error = $errText.Trim() }
    }
    finally {
        $ErrorActionPreference = $prevEap
    }
}

# Check optional tools
$pandocCmd = Get-Command "pandoc" -ErrorAction SilentlyContinue
if (-not $SkipDocx -and -not $pandocCmd) {
    Write-Warning "Pandoc not found in PATH. Cleaned Markdown will be exported, but .docx conversion will be skipped."
    Write-Warning "Install Pandoc on Windows 11 with: winget install JohnMacFarlane.Pandoc"
    $SkipDocx = $true
}

$hasSvgRasterizer = $false
if (-not $SkipDocx -and $FmtLower -eq "svg") {
    $rsvgCmd = Get-Command "rsvg-convert" -ErrorAction SilentlyContinue
    $inkscapeCmd = Get-Command "inkscape" -ErrorAction SilentlyContinue
    if ($rsvgCmd -or $inkscapeCmd) {
        $hasSvgRasterizer = $true
    }
}

$mmdcPath = $null
if (-not $SkipMermaid) {
    $mmdcPath = Resolve-MmdcExecutable
    if ($RenderMermaid -and -not $mmdcPath) {
        Write-Warning "mermaid-cli (mmdc) not found in PATH or %APPDATA%\npm. Mermaid blocks will remain as code blocks."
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
    $pattern = '(?s)\A---\r?\n.*?\r?\n---\r?\n*'
    return [System.Text.RegularExpressions.Regex]::Replace($Text, $pattern, "")
}

function Convert-MermaidBlocks {
    param(
        [string]$Text,
        [string]$BaseName,
        [string]$AssetsOutDir,
        [string]$Format,
        [string]$MmdcExe,
        [bool]$CreateDocxPngFallback
    )

    # Tolerate trailing spaces/tabs on opening and closing mermaid fences
    $pattern = '(?ms)```mermaid[ \t]*\r?\n(.*?)\r?\n```[ \t]*'
    $matchesFound = [System.Text.RegularExpressions.Regex]::Matches($Text, $pattern)
    if ($matchesFound.Count -eq 0) {
        return @{
            MarkdownText = $Text
            DocxMarkdownText = $Text
            MermaidCount = 0
            RenderedCount = 0
            TempFiles = @()
        }
    }

    if ([string]::IsNullOrWhiteSpace($MmdcExe)) {
        return @{
            MarkdownText = $Text
            DocxMarkdownText = $Text
            MermaidCount = $matchesFound.Count
            RenderedCount = 0
            TempFiles = @()
        }
    }

    if (-not (Test-Path -LiteralPath $AssetsOutDir)) {
        New-Item -ItemType Directory -Path $AssetsOutDir -Force | Out-Null
    }

    $utf8NoBomLocal = New-Object System.Text.UTF8Encoding($false)
    $idx = 0
    $rendered = 0
    $tempFiles = New-Object System.Collections.Generic.List[string]

    $mdBuilder = New-Object System.Text.StringBuilder
    $docxBuilder = New-Object System.Text.StringBuilder
    $lastPos = 0

    foreach ($m in $matchesFound) {
        $idx++
        $prefix = $Text.Substring($lastPos, $m.Index - $lastPos)
        [void]$mdBuilder.Append($prefix)
        [void]$docxBuilder.Append($prefix)
        $lastPos = $m.Index + $m.Length

        $mmdCode = $m.Groups[1].Value
        $mmdFile = Join-Path $AssetsOutDir ("{0}-diagram-{1}.mmd" -f $BaseName, $idx)
        $outImgFile = Join-Path $AssetsOutDir ("{0}-diagram-{1}.{2}" -f $BaseName, $idx, $Format)

        [System.IO.File]::WriteAllText($mmdFile, $mmdCode, $utf8NoBomLocal)
        $renderRes = Invoke-MmdcRender -MmdcPath $MmdcExe -InputMmd $mmdFile -OutputImg $outImgFile -Scale 1

        if ($renderRes.Success) {
            $rendered++
            $relImg = "../assets/" + [System.IO.Path]::GetFileName($outImgFile)
            $imgTag = "![Diagram $idx]($relImg)"
            [void]$mdBuilder.Append($imgTag)

            if ($CreateDocxPngFallback) {
                $tmpPngFile = Join-Path $AssetsOutDir ("{0}-diagram-{1}.docx-tmp.png" -f $BaseName, $idx)
                $pngRes = Invoke-MmdcRender -MmdcPath $MmdcExe -InputMmd $mmdFile -OutputImg $tmpPngFile -Scale 2
                if ($pngRes.Success) {
                    $tempFiles.Add($tmpPngFile)
                    $relTmpPng = "../assets/" + [System.IO.Path]::GetFileName($tmpPngFile)
                    [void]$docxBuilder.Append("![Diagram $idx]($relTmpPng)")
                }
                else {
                    [void]$docxBuilder.Append($imgTag)
                }
            }
            else {
                [void]$docxBuilder.Append($imgTag)
            }
        }
        else {
            Write-Warning ("Failed rendering Mermaid diagram #{0} in '{1}': {2}" -f $idx, $BaseName, $renderRes.Error)
            [void]$mdBuilder.Append($m.Value)
            [void]$docxBuilder.Append($m.Value)
        }

        Remove-Item -LiteralPath $mmdFile -Force -ErrorAction SilentlyContinue
    }

    $tail = $Text.Substring($lastPos)
    [void]$mdBuilder.Append($tail)
    [void]$docxBuilder.Append($tail)

    return @{
        MarkdownText = $mdBuilder.ToString()
        DocxMarkdownText = $docxBuilder.ToString()
        MermaidCount = $matchesFound.Count
        RenderedCount = $rendered
        TempFiles = $tempFiles.ToArray()
    }
}

# Collect Markdown files (recursive by default unless -TopLevelOnly is passed)
if ($TopLevelOnly -and -not $IncludeSubdirs) {
    $mdFiles = Get-ChildItem -LiteralPath $ResolvedSource -Filter "*.md" -File
}
else {
    $mdFiles = Get-ChildItem -LiteralPath $ResolvedSource -Filter "*.md" -File -Recurse | Where-Object {
        $_.FullName -notlike "*\templates\*" -and $_.FullName -notlike "*/templates/*"
    }
}

if (-not $mdFiles -or @($mdFiles).Count -eq 0) {
    Write-Warning "No Markdown (.md) files found in '$ResolvedSource'."
    exit 0
}

Write-Host "Exporting documentation for manual Confluence upload..." -ForegroundColor Green
Write-Host "  Source:         $ResolvedSource"
Write-Host "  Output:         $ResolvedOutput"
Write-Host "  Version:        $DocVersion (commit: $GitCommit, date: $ExportDate)"
Write-Host "  Diagram Format: $($FmtLower.ToUpperInvariant()) $(if ($SkipMermaid) { '(skipped)' } elseif ($mmdcPath) { "($mmdcPath)" } else { '(mmdc not installed)' })"
Write-Host ""

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$exportedCount = 0
$docxCount = 0
$totalDiagramsRendered = 0
$mermaidWarnings = New-Object System.Collections.Generic.List[string]
$usedBaseNames = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)

foreach ($file in $mdFiles) {
    $relSource = $file.FullName.Substring($RepoRoot.Length).TrimStart('\', '/').Replace('\', '/')
    $rawBaseName = [System.IO.Path]::GetFileNameWithoutExtension($file.Name)

    # Disambiguate if two subdirectories contain a file with the same name
    $baseName = $rawBaseName
    if (-not $usedBaseNames.Add($baseName)) {
        $relUnderSource = $file.DirectoryName.Substring($ResolvedSource.Length).TrimStart('\', '/')
        if (-not [string]::IsNullOrWhiteSpace($relUnderSource)) {
            $prefix = ($relUnderSource -replace '[\\/]+', '-')
            $baseName = "$prefix-$rawBaseName"
        }
        [void]$usedBaseNames.Add($baseName)
    }

    $rawContent = [System.IO.File]::ReadAllText($file.FullName, [System.Text.Encoding]::UTF8)
    $cleanContent = Remove-YamlFrontmatter -Text $rawContent

    $needDocxFallback = (-not $SkipDocx -and $FmtLower -eq "svg" -and -not $hasSvgRasterizer)
    $mermaidResult = Convert-MermaidBlocks `
        -Text $cleanContent `
        -BaseName $baseName `
        -AssetsOutDir $AssetsDir `
        -Format $FmtLower `
        -MmdcExe $(if ($mmdcPath) { $mmdcPath } else { "" }) `
        -CreateDocxPngFallback:$needDocxFallback

    $totalDiagramsRendered += $mermaidResult.RenderedCount

    if ($mermaidResult.MermaidCount -gt 0 -and $mermaidResult.RenderedCount -lt $mermaidResult.MermaidCount) {
        $mermaidWarnings.Add("$relSource ($($mermaidResult.MermaidCount - $mermaidResult.RenderedCount) of $($mermaidResult.MermaidCount) mermaid diagram(s) not rendered to $($FmtLower.ToUpperInvariant()))")
    }

    $banner = @"
> **Document Control** | **Version:** ``$DocVersion`` | **Date:** ``$ExportDate`` | **Git Commit:** ``$GitCommit`` | **Source:** ``$relSource``
> *Note: Maintained as Docs-as-Code in Git. Please request updates through the repository rather than editing directly in Confluence.*

---

"@

    $finalMarkdown = $banner + $mermaidResult.MarkdownText.TrimStart()
    $outMdFileName = "$baseName.md"
    $outMdPath = Join-Path $MdOutDir $outMdFileName
    [System.IO.File]::WriteAllText($outMdPath, $finalMarkdown, $utf8NoBom)
    $exportedCount++

    $diagSuffix = if ($mermaidResult.RenderedCount -gt 0) { " + $($mermaidResult.RenderedCount) $($FmtLower)" } else { "" }

    if (-not $SkipDocx) {
        $outDocxPath = Join-Path $DocxOutDir ("{0}.docx" -f $baseName)
        $pandocInputPath = $outMdPath
        $tmpDocxMdPath = $null

        if ($mermaidResult.TempFiles.Count -gt 0) {
            $tmpDocxMdPath = Join-Path $MdOutDir ("{0}.docx-tmp.md" -f $baseName)
            $docxMarkdown = $banner + $mermaidResult.DocxMarkdownText.TrimStart()
            [System.IO.File]::WriteAllText($tmpDocxMdPath, $docxMarkdown, $utf8NoBom)
            $pandocInputPath = $tmpDocxMdPath
        }

        try {
            $pandocArgs = @(
                $pandocInputPath,
                "-f", "gfm",
                "-t", "docx",
                "-o", $outDocxPath,
                "--resource-path=$MdOutDir;$AssetsDir"
            )
            if (-not [string]::IsNullOrWhiteSpace($ResolvedRefDoc)) {
                $pandocArgs += "--reference-doc=$ResolvedRefDoc"
            }

            $prevEap = $ErrorActionPreference
            $ErrorActionPreference = "Continue"
            try {
                & pandoc @pandocArgs
                $pandocExit = $LASTEXITCODE
            }
            finally {
                $ErrorActionPreference = $prevEap
            }
            if ($pandocExit -ne 0) {
                throw "Pandoc failed converting '$outMdFileName' (exit code: $pandocExit)."
            }
        }
        finally {
            if ($tmpDocxMdPath -and (Test-Path -LiteralPath $tmpDocxMdPath)) {
                Remove-Item -LiteralPath $tmpDocxMdPath -Force -ErrorAction SilentlyContinue
            }
            foreach ($tf in $mermaidResult.TempFiles) {
                if (Test-Path -LiteralPath $tf) {
                    Remove-Item -LiteralPath $tf -Force -ErrorAction SilentlyContinue
                }
            }
        }

        $docxCount++
        Write-Host "  [OK] $relSource -> md + docx$diagSuffix"
    }
    else {
        Write-Host "  [OK] $relSource -> md$diagSuffix"
    }
}

Write-Host ""
Write-Host "Export completed: $exportedCount Markdown file(s), $docxCount Word (.docx) file(s), $totalDiagramsRendered $($FmtLower.ToUpperInvariant()) diagram(s)." -ForegroundColor Green
Write-Host "  Cleaned Markdown: $MdOutDir"
if ($docxCount -gt 0) {
    Write-Host "  Confluence DOCX:  $DocxOutDir"
}
if ($totalDiagramsRendered -gt 0) {
    Write-Host "  Vector Diagrams:  $AssetsDir (*.$FmtLower)"
}

if ($mermaidWarnings.Count -gt 0) {
    Write-Host ""
    Write-Warning "Files with unrendered Mermaid diagrams (ensure mermaid-cli is installed: npm install -g @mermaid-js/mermaid-cli):"
    foreach ($w in $mermaidWarnings) {
        Write-Warning "  - $w"
    }
}
