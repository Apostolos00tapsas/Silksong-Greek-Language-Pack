[CmdletBinding()]
param()
$ErrorActionPreference = "Stop"
$root = Join-Path ([IO.Path]::GetTempPath()) ("SGP-Stage-Test-" + [guid]::NewGuid().ToString("N"))
$packages = Join-Path $root "Resolved Packages"
$payload = Join-Path $root "Game Payload"
function Assert([bool]$Condition,[string]$Message) { if (-not $Condition) { throw $Message } }
try {
    $loader = Join-Path $packages "silksong_modding-BepInExPack_Silksong\BepInExPack"
    New-Item -ItemType Directory -Force -Path (Join-Path $loader "BepInEx\core") | Out-Null
    Set-Content -LiteralPath (Join-Path $loader "winhttp.dll") -Value "loader"
    Set-Content -LiteralPath (Join-Path $loader "doorstop_config.ini") -Value "doorstop"
    Set-Content -LiteralPath (Join-Path $loader ".doorstop_version") -Value "4"
    Set-Content -LiteralPath (Join-Path $loader "BepInEx\core\BepInEx.dll") -Value "core"

    $plugins = @(
        "CarrieForle-CustomTranslation",
        "CarrieForle-CustomFont",
        "silksong_modding-I18N",
        "silksong_modding-ModMenu",
        "silksong_modding-DataManager",
        "silksong_modding-UnityHelper"
    )
    foreach ($plugin in $plugins) {
        if ($plugin -eq "CarrieForle-CustomTranslation" -or $plugin -eq "CarrieForle-CustomFont") {
            $pluginDir = Join-Path $packages ($plugin + "\plugins")
            New-Item -ItemType Directory -Force -Path $pluginDir | Out-Null
            $dllName = if ($plugin -eq "CarrieForle-CustomTranslation") { "CustomTranslation.dll" } else { "CustomFont.dll" }
            Set-Content -LiteralPath (Join-Path $pluginDir $dllName) -Value "plugin $plugin"
            if ($plugin -eq "CarrieForle-CustomFont") { Set-Content -LiteralPath (Join-Path $pluginDir "CustomFont.pdb") -Value "debug symbols" }
        } elseif ($plugin -eq "silksong_modding-DataManager") {
            $packageRoot = Join-Path $packages $plugin
            New-Item -ItemType Directory -Force -Path (Join-Path $packageRoot "plugins\languages") | Out-Null
            Set-Content -LiteralPath (Join-Path $packageRoot "Silksong.DataManager.dll") -Value "plugin $plugin"
            Set-Content -LiteralPath (Join-Path $packageRoot "plugins\languages\en.json") -Value "{}"
        } else {
            $pluginDir = Join-Path $packages ($plugin + "\BepInEx\plugins\" + $plugin)
            New-Item -ItemType Directory -Force -Path $pluginDir | Out-Null
            $dllName = switch ($plugin) {
                "silksong_modding-I18N" { "Silksong.I18N.dll" }
                "silksong_modding-ModMenu" { "Silksong.ModMenu.dll" }
                "silksong_modding-DataManager" { "Silksong.DataManager.dll" }
                "silksong_modding-UnityHelper" { "UnityHelper.dll" }
            }
            Set-Content -LiteralPath (Join-Path $pluginDir $dllName) -Value "plugin $plugin"
        }
    }

    $monoCore = Join-Path $packages "MonoDetour-MonoDetour\core"
    $monoPatchers = Join-Path $packages "MonoDetour-MonoDetour_BepInEx_5\patchers"
    $wavRoot = Join-Path $packages "SFGrenade-WavLib"
    New-Item -ItemType Directory -Force -Path $monoCore,$monoPatchers,$wavRoot | Out-Null
    Set-Content -LiteralPath (Join-Path $monoCore "com.github.MonoDetour.dll") -Value "core dependency"
    Set-Content -LiteralPath (Join-Path $monoPatchers "com.github.MonoDetour.BepInEx.5.dll") -Value "patcher dependency"
    Set-Content -LiteralPath (Join-Path $wavRoot "WavLib.dll") -Value "root plugin dependency"

    & (Join-Path $PSScriptRoot "Stage-ResolvedPackages.ps1") -PackageDirectory $packages -PayloadDirectory $payload

    Assert (-not (Test-Path -LiteralPath (Join-Path $payload "BepInEx\plugins\CarrieForle-CustomFont\CustomFont.pdb"))) "PDB debug symbols should not be included in the release payload."
    Assert (Test-Path -LiteralPath (Join-Path $payload "_loader\winhttp.dll")) "Loader winhttp.dll was not staged."
    Assert (Test-Path -LiteralPath (Join-Path $payload "_loader\BepInEx\core\BepInEx.dll")) "BepInEx core was not staged."
    Assert (Test-Path -LiteralPath (Join-Path $payload "_loader\.doorstop_version")) "Hidden Doorstop version marker was not staged."
    $expectedDlls = @("CustomTranslation.dll","CustomFont.dll","Silksong.I18N.dll","Silksong.ModMenu.dll","Silksong.DataManager.dll","UnityHelper.dll")
    foreach ($expectedDll in $expectedDlls) {
        Assert (@(Get-ChildItem -LiteralPath (Join-Path $payload "BepInEx\plugins") -Filter $expectedDll -File -Recurse).Count -gt 0) "Plugin DLL was not staged: $expectedDll"
    }
    Assert (Test-Path -LiteralPath (Join-Path $payload "BepInEx\plugins\silksong_modding-DataManager\languages\en.json")) "DataManager root plugins support data was not staged."
    Assert (Test-Path -LiteralPath (Join-Path $payload "BepInEx\core\com.github.MonoDetour.dll")) "MonoDetour core dependency was not staged into BepInEx/core."
    Assert (Test-Path -LiteralPath (Join-Path $payload "BepInEx\patchers\MonoDetour-MonoDetour_BepInEx_5\com.github.MonoDetour.BepInEx.5.dll")) "MonoDetour patcher was not staged into BepInEx/patchers."
    Assert (Test-Path -LiteralPath (Join-Path $payload "BepInEx\plugins\SFGrenade-WavLib\WavLib.dll")) "Root-level plugin DLL was not staged into its plugin folder."
    Assert (Test-Path -LiteralPath (Join-Path $packages "THIRD-PARTY-STAGING.json")) "Staging manifest was not written beside resolved packages."
    Assert (-not (Test-Path -LiteralPath (Join-Path $payload "THIRD-PARTY-STAGING.json"))) "Staging metadata leaked into the game payload."
    Write-Host "Resolved package layout and loader staging test passed."
}
finally {
    if (Test-Path $root) { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
}
