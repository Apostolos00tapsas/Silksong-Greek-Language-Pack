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
    # The single-file upload path used by contributors: payload/translation.zip.
    $zipRepo = Join-Path $root "ArchiveRepository"
    $archiveRoot = Join-Path $root "ArchiveSource"
    $archiveEL = Join-Path $archiveRoot "translation\EL"
    $zipOutput = Join-Path $root "Zip Staged Payload"
    New-Item -ItemType Directory -Force -Path (Join-Path $archiveEL "assets"),(Join-Path $zipRepo "payload") | Out-Null
    Set-Content -LiteralPath (Join-Path $archiveEL "entry.json") -Value '{"General":{"HELLO":"Γεια"}}' -Encoding UTF8
    Set-Content -LiteralPath (Join-Path $archiveEL "metadata.json") -Value '{"Language":"EL"}' -Encoding UTF8
    [IO.File]::WriteAllBytes((Join-Path $archiveEL "assets\text.ttf"),$fontBytes)
    [IO.File]::WriteAllBytes((Join-Path $archiveEL "assets\title.ttf"),$fontBytes)
    Compress-Archive -Path (Join-Path $archiveRoot "translation") -DestinationPath (Join-Path $zipRepo "payload\translation.zip") -Force
    & (Join-Path $PSScriptRoot "Prepare-Release.ps1") -RepositoryRoot $zipRepo -OutputDirectory $zipOutput
    $zipTranslationRoot = Join-Path $zipOutput "BepInEx\plugins\CarrieForle-CustomTranslation\translation\EL"
    Assert (Test-Path -LiteralPath (Join-Path $zipTranslationRoot "entry.json")) "The original translation.zip was not expanded and staged correctly."
    Assert (Test-Path -LiteralPath (Join-Path $zipOutput "BepInEx\plugins\CarrieForle-CustomFont\font.ttf")) "The zip-upload path did not stage CustomFont font.ttf."
    Assert (-not (Test-Path -LiteralPath (Join-Path $zipRepo "payload\translation\EL"))) "The zip-upload test unexpectedly created or modified the source payload directory."

    # A partial expanded directory must be completed from the archive without
    # replacing the newer entry.json in the expanded working tree.
    $partialRepo = Join-Path $root "PartialRepository"
    $partialSource = Join-Path $partialRepo "payload\translation\EL"
    $partialOutput = Join-Path $root "Partial Staged Payload"
    New-Item -ItemType Directory -Force -Path $partialSource | Out-Null
    Set-Content -LiteralPath (Join-Path $partialSource "entry.json") -Value '{"General":{"HELLO":"Latest translation entry"}}' -Encoding UTF8
    New-Item -ItemType Directory -Force -Path (Join-Path $partialRepo "payload") | Out-Null
    Copy-Item -LiteralPath (Join-Path $zipRepo "payload\translation.zip") -Destination (Join-Path $partialRepo "payload\translation.zip")
    & (Join-Path $PSScriptRoot "Prepare-Release.ps1") -RepositoryRoot $partialRepo -OutputDirectory $partialOutput
    $partialTranslationRoot = Join-Path $partialOutput "BepInEx\plugins\CarrieForle-CustomTranslation\translation\EL"
    $partialEntry = Get-Content -LiteralPath (Join-Path $partialTranslationRoot "entry.json") -Raw -Encoding UTF8 | ConvertFrom-Json
    Assert ($partialEntry.General.HELLO -eq "Latest translation entry") "The partial-directory merge replaced the latest entry.json with the archive copy."
    Assert (Test-Path -LiteralPath (Join-Path $partialTranslationRoot "assets\title.ttf")) "The partial-directory merge did not restore the title font from the archive."
    Assert (Test-Path -LiteralPath (Join-Path $partialOutput "BepInEx\plugins\CarrieForle-CustomFont\font.ttf")) "The partial-directory merge did not stage CustomFont font.ttf."

    Write-Host "Translation and font payload staging test passed."
}
finally {
    if (Test-Path $root) { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
}
