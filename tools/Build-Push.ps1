param(
    [ValidateNotNullOrEmpty()]
    [string]$Version = "2026.11.28"
)

$ErrorActionPreference = "Stop"

$exitCode = 0

$root = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$headerPath = Join-Path $root "スクリプト日本語化パッチ.Header.aul2"
$originalHeader = [System.IO.File]::ReadAllBytes($headerPath)
$headerText = [System.IO.File]::ReadAllText(
    $headerPath,
    [System.Text.UTF8Encoding]::new($false)
)

if (-not $headerText.Contains("{version}")) {
    throw "Version placeholder not found: $headerPath"
}

$utf8NoBom = [System.Text.UTF8Encoding]::new($false)

try {
    [System.IO.File]::WriteAllText(
        $headerPath,
        $headerText.Replace("{version}", $Version),
        $utf8NoBom
    )

    Push-Location $root
    try {
        & au2 release --set-version $Version
        $exitCode = $LASTEXITCODE
    }
    finally {
        Pop-Location
    }
}
finally {
    [System.IO.File]::WriteAllBytes($headerPath, $originalHeader)
}

exit $exitCode