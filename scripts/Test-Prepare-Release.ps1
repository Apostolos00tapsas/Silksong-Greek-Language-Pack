[CmdletBinding()]
param()
$ErrorActionPreference = "Stop"
$root = Join-Path ([IO.Path]::GetTempPath()) ("SGP-Prepare-Test-" + [guid]::NewGuid().ToString("N"))
$repo = Join-Path $root "Repository"
$source = Join-Path $repo "payload\translation\EL"
$output = Join-Path $root "Staged Payload"
function Assert([bool]$Condition,[string]$Message) { if (-not $Condition) { throw $Message } }
try {
    New-Item -ItemType Directory -Force -Path (Join-Path $source "assets") | Out-Null
    Set-Content -LiteralPath (Join-Path $source "entry.json") -Value '{"General":{"HELLO":"Γεια"}}' -Encoding UTF8
    Set-Content -LiteralPath (Join-Path $source "metadata.json") -Value '{"Language":"EL"}' -Encoding UTF8
    $fontBytes = [byte[]](0,1,0,0,0,0,0,0)
    [IO.File]::WriteAllBytes((Join-Path $source "assets\text.ttf"),$fontBytes)
    [IO.File]::WriteAllBytes((Join-Path $source "assets\title.ttf"),$fontBytes)

    & (Join-Path $PSScriptRoot "Prepare-Release.ps1") -RepositoryRoot $repo -OutputDirectory $output

    $translationRoot = Join-Path $output "BepInEx\plugins\CarrieForle-CustomTranslation\translation\EL"
    $customFontRoot = Join-Path $output "BepInEx\plugins\CarrieForle-CustomFont"
    Assert (Test-Path -LiteralPath (Join-Path $translationRoot "entry.json")) "Translation entry.json was not staged at the CustomTranslation EL path."
    Assert (Test-Path -LiteralPath (Join-Path $translationRoot "assets\title.ttf")) "Translation title font was not staged."
    Assert (-not (Test-Path -LiteralPath (Join-Path $translationRoot "EL"))) "Translation was nested into an extra EL directory."
    Assert (Test-Path -LiteralPath (Join-Path $customFontRoot "font.ttf")) "CustomFont font.ttf was not staged beside its plugin DLL."
    $sourceHash = (Get-FileHash -LiteralPath (Join-Path $source "assets\text.ttf") -Algorithm SHA256).Hash
    $stagedHash = (Get-FileHash -LiteralPath (Join-Path $customFontRoot "font.ttf") -Algorithm SHA256).Hash
    Assert ($sourceHash -eq $stagedHash) "CustomFont font.ttf does not match the tested text.ttf asset."
    Write-Host "Translation and font payload staging test passed."
}
finally {
    if (Test-Path $root) { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
}
