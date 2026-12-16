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
    $baseUri = [System.Uri]::new($baseFull)
    $targetUri = [System.Uri]::new($targetFull)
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
    if ($package.Name -match '^BepInEx-BepInExPack$') {
        throw "Legacy generic BepInExPack dependency was resolved. It must be redirected to the pinned Silksong loader, never installed as a plugin."
    }
    if ($package.Name -match 'BepInExPack_Silksong') {
        $packRoot = Join-Path $package.FullName "BepInExPack"
        if (-not (Test-Path -LiteralPath $packRoot -PathType Container)) { throw "BepInExPack folder is missing from loader package $($package.Name)." }
        foreach ($required in @("winhttp.dll", "doorstop_config.ini", "BepInEx\core\BepInEx.dll")) {
            if (-not (Test-Path -LiteralPath (Join-Path $packRoot $required) -PathType Leaf)) { throw "Required loader file missing from $($package.Name): $required" }
        }
        foreach ($item in @(Get-ChildItem -LiteralPath $packRoot -File -Recurse -Force | Where-Object Extension -ne ".pdb")) {
            $relative = Get-RelativePathCompat $packRoot $item.FullName
            if ($relative -notmatch '^(BepInEx[\\/]|winhttp\.dll$|doorstop_config\.ini$|\.doorstop_version$)') { continue }
            $target = Join-Path (Join-Path $PayloadDirectory "_loader") $relative
            Copy-Checked -Source $item.FullName -Destination $target
            $staged.Add(("_loader\" + $relative))
        }
        continue
    }

    $bepInExRoot = Join-Path $package.FullName "BepInEx"
    if (Test-Path -LiteralPath $bepInExRoot -PathType Container) {
        $items = @(Get-ChildItem -LiteralPath $bepInExRoot -File -Recurse -Force | Where-Object Extension -ne ".pdb")
        foreach ($item in $items) {
            $relative = Get-RelativePathCompat $package.FullName $item.FullName
            $target = Join-Path $PayloadDirectory $relative
            Copy-Checked -Source $item.FullName -Destination $target
            $staged.Add($relative)
        }
        continue
    }

    # Thunderstore packages can expose BepInEx subfolders at the archive root.
    # Map each one to its actual BepInEx destination instead of nesting it under
    # plugins/<package>/plugins or plugins/<package>/patchers.
    $layoutHandled = $false
    foreach ($layout in @("plugins","patchers","core","config")) {
        $layoutRoot = Join-Path $package.FullName $layout
        if (-not (Test-Path -LiteralPath $layoutRoot -PathType Container)) { continue }
        $layoutItems = @(Get-ChildItem -LiteralPath $layoutRoot -File -Recurse -Force | Where-Object Extension -ne ".pdb")
        foreach ($item in $layoutItems) {
            $relative = Get-RelativePathCompat $layoutRoot $item.FullName
            switch ($layout) {
                "plugins"  { $targetRoot = Join-Path $pluginRoot $package.Name }
                "patchers" { $targetRoot = Join-Path (Join-Path $PayloadDirectory "BepInEx\patchers") $package.Name }
                "core"     { $targetRoot = Join-Path $PayloadDirectory "BepInEx\core" }
                "config"   { $targetRoot = Join-Path $PayloadDirectory "BepInEx\config" }
            }
            $target = Join-Path $targetRoot $relative
            Copy-Checked -Source $item.FullName -Destination $target
            $staged.Add((Get-RelativePathCompat $PayloadDirectory $target))
        }
        $layoutHandled = $true
    }
    # Some packages place their main plugin DLL at the archive root while
    # keeping language assets or other support files under a root plugins/ folder.
    # Stage both, but do not copy DLLs a second time from handled layout folders.
    $layoutNames = @("plugins","patchers","core","config","BepInEx","BepInExPack")
    $dlls = @(Get-ChildItem -LiteralPath $package.FullName -Filter "*.dll" -File -Recurse -Force | Where-Object {
        $relative = Get-RelativePathCompat $package.FullName $_.FullName
        $topLevel = ($relative -split '[\\/]')[0]
        $topLevel -notin $layoutNames
    })
    if ($dlls.Count -eq 0) {
        if (-not $layoutHandled) { $skipped.Add("$($package.Name): no recognized BepInEx layout or DLL found.") }
        continue
    }
    foreach ($dll in $dlls) {
        $relative = Get-RelativePathCompat $package.FullName $dll.FullName
        $target = Join-Path (Join-Path $pluginRoot $package.Name) $relative
        Copy-Checked -Source $dll.FullName -Destination $target
        $staged.Add((Get-RelativePathCompat $PayloadDirectory $target))
    }
}
$requiredPluginDlls = @(
    "CustomTranslation.dll",
    "CustomFont.dll",
    "Silksong.I18N.dll",
    "Silksong.ModMenu.dll",
    "Silksong.DataManager.dll",
    "UnityHelper.dll"
)
$allPluginDlls = @(Get-ChildItem -LiteralPath $pluginRoot -Filter "*.dll" -File -Recurse -ErrorAction SilentlyContinue)
foreach ($requiredDll in $requiredPluginDlls) {
    if (-not ($allPluginDlls | Where-Object Name -eq $requiredDll)) {
        throw "Required plugin DLL was not staged: $requiredDll. Inspect the downloaded package archive layout."
    }
}
$summary = [pscustomobject]@{
    StagedFiles = @($staged | Sort-Object -Unique)
    SkippedPackages = @($skipped)
    StagedAtUtc = [DateTime]::UtcNow.ToString("o")
}
$summary | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $PackageDirectory "THIRD-PARTY-STAGING.json") -Encoding UTF8
Write-Host "Staged $(@($staged | Sort-Object -Unique).Count) dependency files."
$skipped | ForEach-Object { Write-Warning $_ }
