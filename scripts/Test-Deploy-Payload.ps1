[CmdletBinding()]
param()
$ErrorActionPreference = "Stop"
$diagnosticDir = Join-Path (Split-Path -Parent $PSScriptRoot) "_testlogs"
New-Item -ItemType Directory -Force -Path $diagnosticDir | Out-Null
$transcriptPath = Join-Path $diagnosticDir ("SGP-Deploy-Test-" + [guid]::NewGuid().ToString("N") + ".log")
Start-Transcript -Path $transcriptPath -Force | Out-Null
Write-Host "Diagnostic transcript: $transcriptPath"
$root = Join-Path ([IO.Path]::GetTempPath()) ("SGP-Deploy-Test-" + [guid]::NewGuid().ToString("N"))
$game = Join-Path $root "Game"
$payload = Join-Path $root "Payload"
$state = Join-Path $game ".SilksongGreek\state"
$deploy = Join-Path $PSScriptRoot "Deploy-Payload.ps1"
$originalUserProfile = $env:USERPROFILE
$steamRegistryKey = "HKCU:\\Software\\Valve\\Steam\\ActiveProcess"
$steamKeyExisted = Test-Path $steamRegistryKey
$oldActiveUser = Get-ItemProperty -Path $steamRegistryKey -Name ActiveUser -ErrorAction SilentlyContinue
$hadActiveUser = $null -ne $oldActiveUser
if ($hadActiveUser) { $oldActiveUserValue = [int]$oldActiveUser.ActiveUser }
function Assert([bool]$Condition,[string]$Message) { if (-not $Condition) { throw $Message } }
try {
    $env:USERPROFILE = $root
    $saveRoot = Join-Path $root "AppData\LocalLow\Team Cherry\Hollow Knight Silksong"
    $profileOne = Join-Path $saveRoot "12345678"
    $globalDataOriginal = '{"Language":"EN","PreserveMe":"yes"}'
    New-Item -ItemType Directory -Force -Path (Join-Path $game "BepInEx\plugins\Example"),(Join-Path $game "BepInEx\config"),(Join-Path $payload "BepInEx\plugins\Example"),(Join-Path $profileOne "Modded\Global"),$profileTwo | Out-Null
    Set-Content -LiteralPath (Join-Path $profileOne "Modded\Global\io.github.carrieforle.customtranslation.json.dat") -Value $globalDataOriginal -NoNewline
    Set-Content -LiteralPath (Join-Path $game "Hollow Knight Silksong.exe") -Value "test executable"
    Set-Content -LiteralPath (Join-Path $game "BepInEx\plugins\Example\plugin.dll") -Value "original plugin"
    $nl = [Environment]::NewLine
    $fontConfig = "[General]" + $nl + "ReplaceFontMode = Always" + $nl + "FontScale = 1.0" + $nl
    $bepConfig = "[Logging.Console]" + $nl + "Enabled = true" + $nl + "[Logging.Disk]" + $nl + "Enabled = true" + $nl
    Set-Content -LiteralPath (Join-Path $game "BepInEx\config\io.github.carrieforle.customfont.cfg") -Value $fontConfig -NoNewline
    Set-Content -LiteralPath (Join-Path $game "BepInEx\config\BepInEx.cfg") -Value $bepConfig -NoNewline
    New-Item -ItemType Directory -Force -Path (Join-Path $payload "_loader\BepInEx\core") | Out-Null
    Set-Content -LiteralPath (Join-Path $payload "_loader\winhttp.dll") -Value "loader winhttp"
    Set-Content -LiteralPath (Join-Path $payload "_loader\doorstop_config.ini") -Value "loader doorstop"
    Set-Content -LiteralPath (Join-Path $payload "_loader\BepInEx\core\BepInEx.dll") -Value "loader core"
    Set-Content -LiteralPath (Join-Path $payload "BepInEx\plugins\Example\plugin.dll") -Value "greek pack plugin"
    Set-Content -LiteralPath (Join-Path $payload "BepInEx\plugins\Example\new-file.txt") -Value "owned file"
    & $deploy -Mode Install -GameDir $game -PayloadDir $payload -StateDir $state
    Assert ((Get-Content (Join-Path $game "winhttp.dll") -Raw).Trim() -eq "loader winhttp") "Clean-install loader was not installed."
    Assert ((Get-Content (Join-Path $game "BepInEx\core\BepInEx.dll") -Raw).Trim() -eq "loader core") "Clean-install BepInEx core was not installed."
    Assert ((Get-Content (Join-Path $game "BepInEx\plugins\Example\plugin.dll") -Raw).Trim() -eq "greek pack plugin") "Payload file was not installed."
    $globalOneAfter = Get-Content (Join-Path $profileOne "Modded\Global\io.github.carrieforle.customtranslation.json.dat") -Raw | ConvertFrom-Json
    $globalTwoAfter = Get-Content (Join-Path $profileTwo "Modded\Global\io.github.carrieforle.customtranslation.json.dat") -Raw | ConvertFrom-Json
    Assert ($globalOneAfter.Language -eq "EL" -and $globalOneAfter.PreserveMe -eq "yes") "Greek language was not preselected while preserving existing CustomTranslation global data."
    Assert ($globalTwoAfter.Language -eq "EL") "CustomTranslation global data was not created for a second save profile."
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
    Assert ((Get-Content (Join-Path $profileOne "Modded\Global\io.github.carrieforle.customtranslation.json.dat") -Raw).Trim() -eq $globalDataOriginal) "Existing CustomTranslation global data was not restored exactly."
    Assert (-not (Test-Path (Join-Path $profileTwo "Modded\Global\io.github.carrieforle.customtranslation.json.dat"))) "New CustomTranslation global data was not removed on uninstall."
    Assert (-not (Test-Path (Join-Path $game "winhttp.dll"))) "Newly installed loader was not removed on uninstall."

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

    # Existing complete loader installations must never be overwritten or removed.
    New-Item -ItemType Directory -Force -Path (Join-Path $game "BepInEx\core") | Out-Null
    Set-Content -LiteralPath (Join-Path $game "winhttp.dll") -Value "existing loader winhttp"
    Set-Content -LiteralPath (Join-Path $game "doorstop_config.ini") -Value "existing loader doorstop"
    Set-Content -LiteralPath (Join-Path $game "BepInEx\core\BepInEx.dll") -Value "existing loader core"
    & $deploy -Mode Install -GameDir $game -PayloadDir $payload -StateDir $state
    Assert ((Get-Content (Join-Path $game "winhttp.dll") -Raw).Trim() -eq "existing loader winhttp") "Existing loader was overwritten."
    & $deploy -Mode Uninstall -GameDir $game -StateDir $state
    Assert ((Get-Content (Join-Path $game "winhttp.dll") -Raw).Trim() -eq "existing loader winhttp") "Existing loader was removed on uninstall."
    Remove-Item -LiteralPath (Join-Path $game "winhttp.dll"),(Join-Path $game "doorstop_config.ini"),(Join-Path $game "BepInEx\core\BepInEx.dll") -Force

    # Force a mid-deployment conflict after the first payload file was copied.
    New-Item -ItemType Directory -Force -Path (Join-Path $game "BepInEx\plugins\Example\zz-conflict.txt") | Out-Null
    Set-Content -LiteralPath (Join-Path $game "BepInEx\plugins\Example\zz-conflict.txt\keep.txt") -Value "unrelated user data"
    Set-Content -LiteralPath (Join-Path $payload "BepInEx\plugins\Example\00-first.txt") -Value "first deployment file"
    Set-Content -LiteralPath (Join-Path $payload "BepInEx\plugins\Example\zz-conflict.txt") -Value "must conflict"
    $failedAsExpected = $false
    try { & $deploy -Mode Install -GameDir $game -PayloadDir $payload -StateDir $state }
    catch { $failedAsExpected = $true }
    Assert ($failedAsExpected) "Deployment conflict did not fail as expected."
    Assert ((Get-Content (Join-Path $game "BepInEx\plugins\Example\plugin.dll") -Raw).Trim() -eq "original plugin") "Failed deployment did not roll back an overwritten file."
    Assert ((Get-Content (Join-Path $game "BepInEx\plugins\Example\zz-conflict.txt\keep.txt") -Raw).Trim() -eq "unrelated user data") "Failed deployment damaged unrelated user data."
    Assert (-not (Test-Path (Join-Path $game "BepInEx\plugins\Example\00-first.txt"))) "Failed deployment did not roll back a file copied before the conflict."
    Assert (-not (Test-Path $state)) "Failed deployment left a stale backup state."
    Assert ((Get-Content (Join-Path $profileOne "Modded\Global\io.github.carrieforle.customtranslation.json.dat") -Raw).Trim() -eq $globalDataOriginal) "Failed deployment did not restore existing CustomTranslation global data."
    Assert (-not (Test-Path (Join-Path $profileTwo "Modded\Global\io.github.carrieforle.customtranslation.json.dat"))) "Failed deployment did not remove newly created CustomTranslation global data."
    Assert (-not (Test-Path (Join-Path $game "winhttp.dll"))) "Failed deployment did not roll back newly installed loader files."

    # With no save directory yet, seed the active Steam3 account folder.
    $freshUserProfile = Join-Path $root "FreshUser"
    $freshGame = Join-Path $root "FreshGame"
    $freshState = Join-Path $freshGame ".SilksongGreek\state"
    $env:USERPROFILE = $freshUserProfile
    New-Item -ItemType Directory -Force -Path $steamRegistryKey,$freshGame | Out-Null
    New-ItemProperty -Path $steamRegistryKey -Name ActiveUser -PropertyType DWord -Value 12345678 -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $freshGame "Hollow Knight Silksong.exe") -Value "test executable"
    & $deploy -Mode Install -GameDir $freshGame -PayloadDir $payload -StateDir $freshState
    $freshGlobal = Join-Path $freshUserProfile "AppData\LocalLow\Team Cherry\Hollow Knight Silksong\12345678\Modded\Global\io.github.carrieforle.customtranslation.json.dat"
    Assert ((Get-Content $freshGlobal -Raw | ConvertFrom-Json).Language -eq "EL") "Active Steam account save folder was not initialized with Greek language."
    & $deploy -Mode Uninstall -GameDir $freshGame -StateDir $freshState
    Assert (-not (Test-Path $freshGlobal)) "Fresh-profile CustomTranslation data was not removed on uninstall."
    $env:USERPROFILE = $root
    Write-Host "Install/backup/config/rollback/uninstall integration test passed."
}
finally {
    if (Test-Path $root) { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
    try { Stop-Transcript | Out-Null } catch { }
    if ($hadActiveUser) { New-Item -ItemType Directory -Force -Path $steamRegistryKey | Out-Null; Set-ItemProperty -Path $steamRegistryKey -Name ActiveUser -Value $oldActiveUserValue } else { Remove-ItemProperty -Path $steamRegistryKey -Name ActiveUser -ErrorAction SilentlyContinue }
    if (-not $steamKeyExisted) { Remove-Item -LiteralPath $steamRegistryKey -Recurse -Force -ErrorAction SilentlyContinue }
    if ($null -eq $originalUserProfile) { Remove-Item Env:USERPROFILE -ErrorAction SilentlyContinue } else { $env:USERPROFILE = $originalUserProfile }
}
