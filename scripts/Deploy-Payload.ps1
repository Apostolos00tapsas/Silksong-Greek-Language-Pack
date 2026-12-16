[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][ValidateSet("Install","Uninstall")][string]$Mode,
    [Parameter(Mandatory=$true)][string]$GameDir,
    [Parameter(Mandatory=$true)][string]$StateDir,
    [string]$PayloadDir
)
$ErrorActionPreference = "Stop"
$GameDir = [IO.Path]::GetFullPath($GameDir)
$StateDir = [IO.Path]::GetFullPath($StateDir)
$manifestPath = Join-Path $StateDir "manifest.json"
$backupRoot = Join-Path $StateDir "backup"

function Get-SafeTarget([string]$RelativePath) {
    if ([IO.Path]::IsPathRooted($RelativePath) -or $RelativePath -match '(^|[\\/])\.\.([\\/]|$)') { throw "Unsafe payload path: $RelativePath" }
    $target = [IO.Path]::GetFullPath((Join-Path $GameDir $RelativePath))
    $prefix = $GameDir.TrimEnd([IO.Path]::DirectorySeparatorChar) + [IO.Path]::DirectorySeparatorChar
    if (-not $target.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) { throw "Payload path escapes game directory: $RelativePath" }
    return $target
}
function Get-SafeTargetFromBackup([string]$RelativePath) {
    if ([IO.Path]::IsPathRooted($RelativePath) -or $RelativePath -match '(^|[\\/])\.\.([\\/]|$)') { throw "Unsafe backup path: $RelativePath" }
    $target = [IO.Path]::GetFullPath((Join-Path $backupRoot $RelativePath))
    $prefix = $backupRoot.TrimEnd([IO.Path]::DirectorySeparatorChar) + [IO.Path]::DirectorySeparatorChar
    if (-not $target.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) { throw "Backup path escapes state directory: $RelativePath" }
    return $target
}
function Restore-Manifest {
    if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) { Write-Host "No ownership manifest found; nothing to restore."; return }
    $manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
    foreach ($item in @($manifest.Files | Sort-Object { $_.Path.Length } -Descending)) {
        $target = Get-SafeTarget ([string]$item.Path)
        if ($item.Existed) {
            $backup = Get-SafeTargetFromBackup ([string]$item.Path)
            if (Test-Path -LiteralPath $backup -PathType Leaf) {
                New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target) | Out-Null
                Copy-Item -LiteralPath $backup -Destination $target -Force
            } else { Write-Warning "Backup missing; leaving current file untouched: $($item.Path)" }
        } elseif (Test-Path -LiteralPath $target -PathType Leaf) { Remove-Item -LiteralPath $target -Force }
    }
    foreach ($dir in @($manifest.Directories | Sort-Object Length -Descending)) {
        $full = Get-SafeTarget ([string]$dir)
        if (Test-Path -LiteralPath $full -PathType Container) {
            if (@(Get-ChildItem -LiteralPath $full -Force).Count -eq 0) { Remove-Item -LiteralPath $full -Force }
        }
    }
    Remove-Item -LiteralPath $StateDir -Recurse -Force -ErrorAction SilentlyContinue
}
if ($Mode -eq "Uninstall") { Restore-Manifest; exit 0 }
if ([string]::IsNullOrWhiteSpace($PayloadDir) -or -not (Test-Path -LiteralPath $PayloadDir -PathType Container)) { throw "Payload directory not found: $PayloadDir" }
if (-not (Test-Path -LiteralPath (Join-Path $GameDir "Hollow Knight Silksong.exe") -PathType Leaf)) { throw "Selected directory is not a Hollow Knight: Silksong installation." }
if (Test-Path -LiteralPath $manifestPath) { throw "Existing installation manifest found. Uninstall the previous version first." }
$files = @(Get-ChildItem -LiteralPath $PayloadDir -File -Recurse)
if ($files.Count -eq 0) { throw "Staged payload is empty." }
$records = [Collections.Generic.List[object]]::new()
$directories = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
New-Item -ItemType Directory -Force -Path $backupRoot | Out-Null
try {
    foreach ($file in $files) {
        $relative = [IO.Path]::GetRelativePath([IO.Path]::GetFullPath($PayloadDir), $file.FullName)
        $target = Get-SafeTarget $relative
        $parent = Split-Path -Parent $relative
        while (-not [string]::IsNullOrWhiteSpace($parent) -and $parent -ne ".") {
            [void]$directories.Add($parent); $parent = Split-Path -Parent $parent
        }
        $existed = Test-Path -LiteralPath $target -PathType Leaf
        if (Test-Path -LiteralPath $target -PathType Container) { throw "Directory conflicts with payload file: $relative" }
        if ($existed) {
            $backup = Get-SafeTargetFromBackup $relative
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $backup) | Out-Null
            Copy-Item -LiteralPath $target -Destination $backup -Force
        }
        $records.Add([pscustomobject]@{Path=$relative;Existed=$existed})
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target) | Out-Null
        Copy-Item -LiteralPath $file.FullName -Destination $target -Force
    }
    $fontConfig = Join-Path $GameDir "BepInEx\config\io.github.carrieforle.customfont.cfg"
    if (Test-Path -LiteralPath $fontConfig -PathType Leaf) {
        $relative = "BepInEx\config\io.github.carrieforle.customfont.cfg"
        if (-not ($records | Where-Object Path -eq $relative)) {
            $backup = Get-SafeTargetFromBackup $relative; New-Item -ItemType Directory -Force -Path (Split-Path -Parent $backup) | Out-Null
            Copy-Item -LiteralPath $fontConfig -Destination $backup -Force
            $records.Add([pscustomobject]@{Path=$relative;Existed=$true})
        }
        $cfg = Get-Content -LiteralPath $fontConfig -Raw -Encoding UTF8
        if ($cfg -match '(?m)^\s*FontScale\s*=') { $cfg = [regex]::Replace($cfg,'(?m)^\s*FontScale\s*=.*$', 'FontScale = 0.75') } else { $cfg += [Environment]::NewLine + "FontScale = 0.75" + [Environment]::NewLine }
        if ($cfg -notmatch '(?m)^\s*\[General\]\s*$') { $cfg = "[General]" + [Environment]::NewLine + $cfg }
        if ($cfg -match '(?m)^\s*ReplaceFontMode\s*=') { $cfg = [regex]::Replace($cfg,'(?m)^\s*ReplaceFontMode\s*=.*$', 'ReplaceFontMode = EffectedByLanguage') } else { $cfg = [regex]::Replace($cfg,'(?m)^\s*\[General\]\s*$', "[General]" + [Environment]::NewLine + "ReplaceFontMode = EffectedByLanguage") }
        Set-Content -LiteralPath $fontConfig -Value $cfg -Encoding UTF8
    }
    $bepConfig = Join-Path $GameDir "BepInEx\config\BepInEx.cfg"
    if (Test-Path -LiteralPath $bepConfig -PathType Leaf) {
        $relative = "BepInEx\config\BepInEx.cfg"
        if (-not ($records | Where-Object Path -eq $relative)) {
            $backup = Get-SafeTargetFromBackup $relative; New-Item -ItemType Directory -Force -Path (Split-Path -Parent $backup) | Out-Null
            Copy-Item -LiteralPath $bepConfig -Destination $backup -Force
            $records.Add([pscustomobject]@{Path=$relative;Existed=$true})
        }
        $cfg = Get-Content -LiteralPath $bepConfig -Raw -Encoding UTF8
        $cfg = [regex]::Replace($cfg,'(?ms)(\[Logging\.Console\].*?^\s*Enabled\s*=\s*)true','$1false')
        Set-Content -LiteralPath $bepConfig -Value $cfg -Encoding UTF8
    }
    $manifest = [pscustomobject]@{Product="Silksong Greek Language Pack";Version="0.1.0";InstalledAtUtc=[DateTime]::UtcNow.ToString("o");Files=@($records);Directories=@($directories)}
    New-Item -ItemType Directory -Force -Path $StateDir | Out-Null
    $manifest | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $manifestPath -Encoding UTF8
    Write-Host "Payload installed. Backup manifest: $manifestPath"
}
catch {
    Write-Error "Install failed; attempting rollback. $($_.Exception.Message)"
    if ($records.Count -gt 0) {
        New-Item -ItemType Directory -Force -Path $StateDir | Out-Null
        [pscustomobject]@{Files=@($records);Directories=@($directories)} | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $manifestPath -Encoding UTF8
        Restore-Manifest
    } else { Remove-Item -LiteralPath $StateDir -Recurse -Force -ErrorAction SilentlyContinue }
    throw
}
