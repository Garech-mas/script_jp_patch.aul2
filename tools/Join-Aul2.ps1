param(
    [string]$Output = "release\スクリプト日本語化パッチ.aul2",
    [string]$Header = "スクリプト日本語化パッチ.Header.aul2",
    [string]$ContentsDir = "Contents"
)

$ErrorActionPreference = "Stop"

$root = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$outputPath = [System.IO.Path]::GetFullPath((Join-Path $root $Output))
$headerPath = Join-Path $root $Header
$contentsPath = Join-Path $root $ContentsDir
$utf8NoBom = [System.Text.UTF8Encoding]::new($false)

Write-Host "Root:     $root"
Write-Host "Output:   $outputPath"
Write-Host "Header:   $headerPath"
Write-Host "Contents: $contentsPath"

if (-not (Test-Path -LiteralPath $headerPath)) {
    throw "Header file not found: $headerPath"
}

if (-not (Test-Path -LiteralPath $contentsPath)) {
    throw "Contents directory not found: $contentsPath"
}

$outputDirectory = Split-Path -Parent $outputPath

Write-Host "Output directory: $outputDirectory"

New-Item -ItemType Directory -Path $outputDirectory -Force | Out-Null

Write-Host "Output directory exists: $(Test-Path -LiteralPath $outputDirectory)"

$headerText = [System.IO.File]::ReadAllText($headerPath, $utf8NoBom)
$headerText = $headerText.Replace("{version}", "")

$newline = if ($headerText.Contains("`r`n")) { "`r`n" } else { "`n" }

$parts = [System.Collections.Generic.List[string]]::new()
$parts.Add($headerText.TrimEnd("`r", "`n"))

$contentFiles = Get-ChildItem -LiteralPath $contentsPath -Filter "*.aul2" -File | Sort-Object Name

foreach ($file in $contentFiles) {
    $parts.Add(
        [System.IO.File]::ReadAllText($file.FullName, $utf8NoBom).TrimEnd("`r", "`n")
    )
}

$outputText = $parts -join ($newline + $newline)

Write-Host "Writing: $outputPath"

[System.IO.File]::WriteAllText(
    $outputPath,
    $outputText,
    $utf8NoBom
)

Write-Host "Exists after write: $(Test-Path -LiteralPath $outputPath)"
Write-Host "Wrote $outputPath"