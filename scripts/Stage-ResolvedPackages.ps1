[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][string]$PackageDirectory,
    [Parameter(Mandatory=$true)][string]$PayloadDirectory
)
$ErrorActionPreference = "Stop"
if (-not (Test-Path -LiteralPath $PackageDirectory -PathType Container)) { throw "Resolved package directory not found: $PackageDirectory" }
New-Item -ItemType Directory -Force -Path $PayloadDirectory | Out-Null
$pluginRoot = Join-Path $PayloadDirectory "BepInEx\plugins"
$staged = [Collections.Generic.List[string]]::new()
$skipped = [Collections.Generic.List[string]]::new()

function Get-RelativePathCompat([string]$BasePath,[string]$TargetPath) {
    $baseFull = [IO.Path]::GetFullPath($BasePath).TrimEnd([IO.Path]::DirectorySeparatorChar) + [IO.Path]::DirectorySeparatorChar
    $targetFull = [IO.Path]::GetFullPath($TargetPath)
    $baseUri = New-Object System.Uri($baseFull)
    $targetUri = New-Object System.Uri($targetFull)
    return [Uri]::UnescapeDataString($baseUri.MakeRelativeUri($targetUri).ToString()).Replace('/', [IO.Path]::DirectorySeparatorChar)
}
function Copy-Checked([string]$Source,[string]$Destination) {
    $parent = Split-Path -Parent $Destination
    New-Item -ItemType Directory -Force -Path $parent | Out-Null
    if (Test-Path -LiteralPath $Destination -PathType Leaf) {
        $a = (Get-FileHash -LiteralPath $Source -Algorithm SHA256).Hash
        $b = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
        if ($a -ne $b) { throw "Two packages provide different files at the same install path: $Destination" }
        return
    }
    Copy-Item -LiteralPath $Source -Destination $Destination
}
$packageDirs = @(Get-ChildItem -LiteralPath $PackageDirectory -Directory | Where-Object Name -ne ".cache")
foreach ($package in $packageDirs) {
    if ($package.Name -match 'BepInExPack_Silksong') {
        $skipped.Add("$($package.Name): loader package is deliberately not copied over an existing game installation.")
        continue
    }
    $bepInExRoot = Join-Path $package.FullName "BepInEx"
    if (Test-Path -LiteralPath $bepInExRoot -PathType Container) {
        $items = @(Get-ChildItem -LiteralPath $bepInExRoot -File -Recurse)
        foreach ($item in $items) {
            $relative = (Get-RelativePathCompat $package.FullName $item.FullName)
            $target = Join-Path $PayloadDirectory $relative
            Copy-Checked -Source $item.FullName -Destination $target
            $staged.Add($relative)
        }
    } else {
        $dlls = @(Get-ChildItem -LiteralPath $package.FullName -Filter "*.dll" -File -Recurse)
        if ($dlls.Count -eq 0) {
            $skipped.Add("$($package.Name): no BepInEx directory or DLL found.")
            continue
        }
        foreach ($dll in $dlls) {
            $relative = (Get-RelativePathCompat $package.FullName $dll.FullName)
            $target = Join-Path (Join-Path $pluginRoot $package.Name) $relative
            Copy-Checked -Source $dll.FullName -Destination $target
            $staged.Add((Get-RelativePathCompat $PayloadDirectory $target))
        }
    }
}
$requiredPlugins = @(
    "CarrieForle-CustomTranslation",
    "CarrieForle-CustomFont",
    "silksong_modding-I18N",
    "silksong_modding-ModMenu",
    "silksong_modding-DataManager",
    "silksong_modding-UnityHelper"
)
foreach ($required in $requiredPlugins) {
    $folder = Join-Path $pluginRoot $required
    $hasDll = (Test-Path -LiteralPath $folder -PathType Container) -and
        (@(Get-ChildItem -LiteralPath $folder -Filter "*.dll" -File -Recurse -ErrorAction SilentlyContinue).Count -gt 0)
    if (-not $hasDll) { throw "Required plugin DLL was not staged: $required. Inspect the downloaded package archive layout." }
}
$summary = [pscustomobject]@{
    StagedFiles = @($staged | Sort-Object -Unique)
    SkippedPackages = @($skipped)
    StagedAtUtc = [DateTime]::UtcNow.ToString("o")
}
$summary | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $PayloadDirectory "THIRD-PARTY-STAGING.json") -Encoding UTF8
Write-Host "Staged $(@($staged | Sort-Object -Unique).Count) dependency files."
$skipped | ForEach-Object { Write-Warning $_ }
