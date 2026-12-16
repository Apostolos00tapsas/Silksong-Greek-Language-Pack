[CmdletBinding()]
param()
$ErrorActionPreference = "Stop"
$root = Join-Path ([IO.Path]::GetTempPath()) ("SGP-Deploy-Test-" + [guid]::NewGuid().ToString("N"))
$game = Join-Path $root "Game"
$payload = Join-Path $root "Payload"
$state = Join-Path $game ".SilksongGreek\state"
$deploy = Join-Path $PSScriptRoot "Deploy-Payload.ps1"
function Assert([bool]$Condition,[string]$Message) { if (-not $Condition) { throw $Message } }
try {
    New-Item -ItemType Directory -Force -Path (Join-Path $game "BepInEx\plugins\Example"),(Join-Path $game "BepInEx\config"),(Join-Path $payload "BepInEx\plugins\Example") | Out-Null
    Set-Content -LiteralPath (Join-Path $game "Hollow Knight Silksong.exe") -Value "test executable"
    Set-Content -LiteralPath (Join-Path $game "BepInEx\plugins\Example\plugin.dll") -Value "original plugin"
    $nl = [Environment]::NewLine
    $fontConfig = "[General]" + $nl + "ReplaceFontMode = Always" + $nl + "FontScale = 1.0" + $nl
    $bepConfig = "[Logging.Console]" + $nl + "Enabled = true" + $nl + "[Logging.Disk]" + $nl + "Enabled = true" + $nl
    Set-Content -LiteralPath (Join-Path $game "BepInEx\config\io.github.carrieforle.customfont.cfg") -Value $fontConfig -NoNewline
    Set-Content -LiteralPath (Join-Path $game "BepInEx\config\BepInEx.cfg") -Value $bepConfig -NoNewline
    Set-Content -LiteralPath (Join-Path $payload "BepInEx\plugins\Example\plugin.dll") -Value "greek pack plugin"
    Set-Content -LiteralPath (Join-Path $payload "BepInEx\plugins\Example\new-file.txt") -Value "owned file"
    & $deploy -Mode Install -GameDir $game -PayloadDir $payload -StateDir $state
    Assert ((Get-Content (Join-Path $game "BepInEx\plugins\Example\plugin.dll") -Raw).Trim() -eq "greek pack plugin") "Payload file was not installed."
    Assert ((Get-Content (Join-Path $game "BepInEx\plugins\Example\new-file.txt") -Raw).Trim() -eq "owned file") "New payload file was not installed."
    $fontAfter = Get-Content (Join-Path $game "BepInEx\config\io.github.carrieforle.customfont.cfg") -Raw
    Assert ($fontAfter -match '(?m)^ReplaceFontMode\s*=\s*EffectedByLanguage') "CustomFont language mode was not applied."
    Assert ($fontAfter -match '(?m)^FontScale\s*=\s*0\.75') "CustomFont scale was not applied."
    $bepAfter = Get-Content (Join-Path $game "BepInEx\config\BepInEx.cfg") -Raw
    Assert ($bepAfter -match '(?ms)\[Logging\.Console\].*?Enabled\s*=\s*false') "BepInEx console was not disabled."
    Assert ($bepAfter -match '(?ms)\[Logging\.Disk\].*?Enabled\s*=\s*true') "BepInEx disk logging was not preserved."
    & $deploy -Mode Uninstall -GameDir $game -StateDir $state
    Assert ((Get-Content (Join-Path $game "BepInEx\plugins\Example\plugin.dll") -Raw).Trim() -eq "original plugin") "Original plugin was not restored."
    Assert (-not (Test-Path (Join-Path $game "BepInEx\plugins\Example\new-file.txt"))) "Newly installed file was not removed."
    Assert ((Get-Content (Join-Path $game "BepInEx\config\io.github.carrieforle.customfont.cfg") -Raw).Trim() -eq $fontConfig.Trim()) "CustomFont config was not restored exactly."
    Assert ((Get-Content (Join-Path $game "BepInEx\config\BepInEx.cfg") -Raw).Trim() -eq $bepConfig.Trim()) "BepInEx config was not restored exactly."
    Assert (-not (Test-Path $state)) "Backup state was not cleaned after restore."

    # A clean BepInEx setup may not have generated either config yet.
    Remove-Item -LiteralPath (Join-Path $game "BepInEx\config\io.github.carrieforle.customfont.cfg") -Force
    Remove-Item -LiteralPath (Join-Path $game "BepInEx\config\BepInEx.cfg") -Force
    & $deploy -Mode Install -GameDir $game -PayloadDir $payload -StateDir $state
    $fontCreated = Get-Content (Join-Path $game "BepInEx\config\io.github.carrieforle.customfont.cfg") -Raw
    $bepCreated = Get-Content (Join-Path $game "BepInEx\config\BepInEx.cfg") -Raw
    Assert ($fontCreated -match '(?m)^FontScale\s*=\s*0\.75') "Missing CustomFont config was not created with the tested scale."
    Assert ($bepCreated -match '(?ms)\[Logging\.Console\].*?Enabled\s*=\s*false') "Missing BepInEx config was not created with hidden console."
    Assert ($bepCreated -match '(?ms)\[Logging\.Disk\].*?Enabled\s*=\s*true') "Missing BepInEx config was not created with disk logging."
    & $deploy -Mode Uninstall -GameDir $game -StateDir $state
    Assert (-not (Test-Path (Join-Path $game "BepInEx\config\io.github.carrieforle.customfont.cfg"))) "New CustomFont config was not removed on uninstall."
    Assert (-not (Test-Path (Join-Path $game "BepInEx\config\BepInEx.cfg"))) "New BepInEx config was not removed on uninstall."

    # Force a mid-deployment conflict after the first payload file was copied.
    New-Item -ItemType Directory -Force -Path (Join-Path $game "BepInEx\plugins\Example\new-file.txt") | Out-Null
    Set-Content -LiteralPath (Join-Path $game "BepInEx\plugins\Example\new-file.txt\keep.txt") -Value "unrelated user data"
    $failedAsExpected = $false
    try { & $deploy -Mode Install -GameDir $game -PayloadDir $payload -StateDir $state }
    catch { $failedAsExpected = $true }
    Assert ($failedAsExpected) "Deployment conflict did not fail as expected."
    Assert ((Get-Content (Join-Path $game "BepInEx\plugins\Example\plugin.dll") -Raw).Trim() -eq "original plugin") "Failed deployment did not roll back an overwritten file."
    Assert ((Get-Content (Join-Path $game "BepInEx\plugins\Example\new-file.txt\keep.txt") -Raw).Trim() -eq "unrelated user data") "Failed deployment damaged unrelated user data."
    Assert (-not (Test-Path $state)) "Failed deployment left a stale backup state."
    Write-Host "Install/backup/config/rollback/uninstall integration test passed."
}
finally {
    if (Test-Path $root) { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
}
