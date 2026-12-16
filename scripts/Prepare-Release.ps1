[CmdletBinding()]
param(
    [string]$RepositoryRoot = (Split-Path -Parent $PSScriptRoot),
    [string]$OutputDirectory = (Join-Path (Split-Path -Parent $PSScriptRoot) "build\payload")
)
$ErrorActionPreference = "Stop"

$translationSource = Join-Path $RepositoryRoot "payload\translation\EL"
$tempExtraction = $null
if (-not (Test-Path -LiteralPath $translationSource -PathType Container)) {
    $translationArchive = Join-Path $RepositoryRoot "payload\translation.zip"
    if (-not (Test-Path -LiteralPath $translationArchive -PathType Leaf)) {
        throw "Translation payload not found. Provide payload\translation\EL or upload the original archive as payload\translation.zip."
    }
    $tempExtraction = Join-Path ([IO.Path]::GetTempPath()) ("SilksongGreekTranslation-" + [guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Force -Path $tempExtraction | Out-Null
    Expand-Archive -LiteralPath $translationArchive -DestinationPath $tempExtraction -Force
    $translationSource = Join-Path $tempExtraction "translation\EL"
    if (-not (Test-Path -LiteralPath $translationSource -PathType Container)) {
        Remove-Item -LiteralPath $tempExtraction -Recurse -Force -ErrorAction SilentlyContinue
        throw "The translation archive does not contain translation\EL."
    }
}
$required = @(
    (Join-Path $translationSource "entry.json"),
    (Join-Path $translationSource "metadata.json"),
    (Join-Path $translationSource "assets\text.ttf"),
    (Join-Path $translationSource "assets\title.ttf")
)
$missing = @($required | Where-Object { -not (Test-Path -LiteralPath $_ -PathType Leaf) })
if ($missing.Count -gt 0) {
    throw ("Greek release payload is incomplete. Missing: " + ($missing -join "; "))
}

$entry = Get-Content -LiteralPath (Join-Path $translationSource "entry.json") -Raw -Encoding UTF8 | ConvertFrom-Json
if ($entry -isnot [System.Management.Automation.PSCustomObject]) {
    throw "entry.json must contain a JSON object."
}
$metadata = Get-Content -LiteralPath (Join-Path $translationSource "metadata.json") -Raw -Encoding UTF8 | ConvertFrom-Json
if ($metadata.Language -ne "EL") {
    throw "metadata.json must declare Language=EL."
}

# Validate both font files as TrueType/OpenType sfnt files before staging.
foreach ($fontPath in @((Join-Path $translationSource "assets\text.ttf"), (Join-Path $translationSource "assets\title.ttf"))) {
    $stream = [System.IO.File]::OpenRead($fontPath)
    try {
        $header = New-Object byte[] 4
        if ($stream.Read($header, 0, 4) -ne 4) { throw "Font file is truncated: $fontPath" }
        $signature = [System.BitConverter]::ToString($header)
        if ($signature -notin @("00-01-00-00", "4F-54-54-4F", "74-72-75-65")) {
            throw "Unsupported font signature '$signature' in $fontPath"
        }
    }
    finally { $stream.Dispose() }
}

if (Test-Path -LiteralPath $OutputDirectory) {
    Remove-Item -LiteralPath $OutputDirectory -Recurse -Force
}
$translationDestination = Join-Path $OutputDirectory "BepInEx\plugins\CarrieForle-CustomTranslation\translation\EL"
$customFontDestination = Join-Path $OutputDirectory "BepInEx\plugins\CarrieForle-CustomFont"
New-Item -ItemType Directory -Force -Path $translationDestination, $customFontDestination | Out-Null
Get-ChildItem -LiteralPath $translationSource -Force | Copy-Item -Destination $translationDestination -Recurse -Force

# CustomFont expects font.ttf beside its plugin DLL. The tested font is the
# same asset as translation/EL/assets/text.ttf; stage it at the plugin root.
Copy-Item -LiteralPath (Join-Path $translationSource "assets\text.ttf") -Destination (Join-Path $customFontDestination "font.ttf")

if ($tempExtraction -and (Test-Path -LiteralPath $tempExtraction)) {
    Remove-Item -LiteralPath $tempExtraction -Recurse -Force -ErrorAction SilentlyContinue
}

$forbidden = @("entry_org.json", "inspect_silksong_json.py", "Hollow Knight Silksong.exe", "UnityPlayer.dll", "winhttp.dll")
$foundForbidden = @(Get-ChildItem -LiteralPath $OutputDirectory -Recurse -File | Where-Object { $forbidden -contains $_.Name })
if ($foundForbidden.Count -gt 0) {
    throw ("Forbidden file found in release payload: " + (($foundForbidden | ForEach-Object FullName) -join "; "))
}

Write-Host "Greek translation and CustomFont payload validated and staged."
