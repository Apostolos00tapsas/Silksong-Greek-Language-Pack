[CmdletBinding()]
param(
    [switch]$SkipCompile
)
$ErrorActionPreference = "Stop"
$repoRoot = Split-Path -Parent $PSScriptRoot
$buildRoot = Join-Path $repoRoot "build"
$packageRoot = Join-Path $buildRoot "resolved-packages"
$payloadRoot = Join-Path $buildRoot "payload"
$metadataRoot = Join-Path $buildRoot "metadata"

New-Item -ItemType Directory -Force -Path $buildRoot,$metadataRoot | Out-Null
& (Join-Path $PSScriptRoot "Resolve-Thunderstore.ps1") -Destination $packageRoot
& (Join-Path $PSScriptRoot "Prepare-Release.ps1") -RepositoryRoot $repoRoot -OutputDirectory $payloadRoot
& (Join-Path $PSScriptRoot "Stage-ResolvedPackages.ps1") -PackageDirectory $packageRoot -PayloadDirectory $payloadRoot

# Build the small compatibility plugin against the pinned Silksong game libraries.
$runtimeFixProject = Join-Path $repoRoot "runtime-fixes\SilksongGreek.RuntimeFixes.csproj"
$runtimeFixOutput = Join-Path $buildRoot "runtime-fixes"
& dotnet build $runtimeFixProject --configuration Release --output $runtimeFixOutput
if ($LASTEXITCODE -ne 0) { throw "Runtime fixes plugin compilation failed with exit code $LASTEXITCODE." }
$runtimeFixDll = Join-Path $runtimeFixOutput "SilksongGreek.RuntimeFixes.dll"
if (-not (Test-Path -LiteralPath $runtimeFixDll -PathType Leaf)) { throw "Runtime fixes plugin DLL was not produced." }
$runtimeFixTarget = Join-Path $payloadRoot "BepInEx\plugins\SilksongGreek.RuntimeFixes"
New-Item -ItemType Directory -Force -Path $runtimeFixTarget | Out-Null
Copy-Item -LiteralPath $runtimeFixDll -Destination $runtimeFixTarget -Force

$requiredPluginDlls = @(
    "CustomTranslation.dll",
    "CustomFont.dll",
    "Silksong.I18N.dll",
    "Silksong.ModMenu.dll",
    "Silksong.DataManager.dll",
    "UnityHelper.dll",
    "SilksongGreek.RuntimeFixes.dll"
)
$allPluginDlls = @(Get-ChildItem -LiteralPath (Join-Path $payloadRoot "BepInEx\plugins") -Filter "*.dll" -File -Recurse -ErrorAction SilentlyContinue)
foreach ($requiredDll in $requiredPluginDlls) {
    if (-not ($allPluginDlls | Where-Object Name -eq $requiredDll)) { throw "Required plugin DLL missing from final payload: $requiredDll" }
}
foreach ($required in @("_loader\winhttp.dll","_loader\doorstop_config.ini","_loader\BepInEx\core\BepInEx.dll")) {
    if (-not (Test-Path -LiteralPath (Join-Path $payloadRoot $required) -PathType Leaf)) {
        throw "Clean-install loader file missing from final payload: $required"
    }
}

$packageManifest = Join-Path $packageRoot "THIRD-PARTY-MANIFEST.json"
$stagingManifest = Join-Path $packageRoot "THIRD-PARTY-STAGING.json"
foreach ($source in @($packageManifest,$stagingManifest)) {
    if (-not (Test-Path -LiteralPath $source -PathType Leaf)) { throw "Build metadata missing: $source" }
    Copy-Item -LiteralPath $source -Destination $metadataRoot -Force
}

$forbidden = @("Hollow Knight Silksong.exe","UnityPlayer.dll","GameAssembly.dll","winhttp.dll","entry_org.json","inspect_silksong_json.py")
$unexpected = @(Get-ChildItem -LiteralPath $payloadRoot -File -Recurse -Force | Where-Object { $forbidden -contains $_.Name -and $_.FullName -notmatch '[\\/]_loader[\\/]winhttp\.dll$' })
if ($unexpected.Count -gt 0) { throw "Forbidden file found in release payload: $($unexpected.FullName -join '; ')" }

if ($SkipCompile) {
    Write-Host "Payload staging and validation completed. Inno Setup compilation skipped."
    exit 0
}

$iscc = (Get-Command "ISCC.exe" -ErrorAction SilentlyContinue).Source
if (-not $iscc) {
    $candidates = @(
        (Join-Path $env:ProgramFiles "Inno Setup 6\ISCC.exe"),
        (Join-Path ([Environment]::GetEnvironmentVariable("ProgramFiles(x86)")) "Inno Setup 6\ISCC.exe")
    ) | Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Leaf) }
    if ($candidates.Count -gt 0) { $iscc = $candidates[0] }
}
if (-not $iscc) { throw "Inno Setup 6 compiler (ISCC.exe) not found. Install Inno Setup 6 before building." }

$iss = Join-Path $repoRoot "installer\inno-setup\SilksongGreek.iss"
& $iscc "/Qp" $iss
if ($LASTEXITCODE -ne 0) { throw "Inno Setup compilation failed with exit code $LASTEXITCODE." }
$installer = Join-Path $repoRoot "dist\Silksong-Greek-Setup-1.0.0.exe"
if (-not (Test-Path -LiteralPath $installer -PathType Leaf)) { throw "ISCC completed but the expected installer was not created: $installer" }
Write-Host "Installer built successfully: $installer"
& (Join-Path $PSScriptRoot "Build-Manager.ps1") -RepositoryRoot $repoRoot -PayloadDirectory $payloadRoot -OutputDirectory (Join-Path $repoRoot "dist")
