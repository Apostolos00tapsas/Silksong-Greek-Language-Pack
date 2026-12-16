[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][ValidateSet("Install","Uninstall")][string]$Mode,
    [Parameter(Mandatory=$true)][string]$GameDir,
    [Parameter(Mandatory=$true)][string]$StateDir,
    [string]$PayloadDir,
    [string]$SaveDataRoot = (Join-Path $env:USERPROFILE "AppData\LocalLow\Team Cherry\Hollow Knight Silksong")
)
$ErrorActionPreference = "Stop"
$GameDir = [IO.Path]::GetFullPath($GameDir)
$StateDir = [IO.Path]::GetFullPath($StateDir)
$manifestPath = Join-Path $StateDir "manifest.json"
$backupRoot = Join-Path $StateDir "backup"

function Get-RelativePathCompat([string]$BasePath,[string]$TargetPath) {
    $baseFull = [IO.Path]::GetFullPath($BasePath).TrimEnd([IO.Path]::DirectorySeparatorChar) + [IO.Path]::DirectorySeparatorChar
    $targetFull = [IO.Path]::GetFullPath($TargetPath)
    $baseUri = [System.Uri]::new($baseFull)
    $targetUri = [System.Uri]::new($targetFull)
    return [Uri]::UnescapeDataString($baseUri.MakeRelativeUri($targetUri).ToString()).Replace('/', [IO.Path]::DirectorySeparatorChar)
}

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
function Get-SafeSaveTarget([string]$Path) {
    $root = [IO.Path]::GetFullPath($SaveDataRoot)
    $prefix = $root.TrimEnd([IO.Path]::DirectorySeparatorChar) + [IO.Path]::DirectorySeparatorChar
    $target = [IO.Path]::GetFullPath($Path)
    if (-not $target.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Save-data target escapes the Silksong save directory: $Path"
    }
    return $target
}
function Get-SaveRoots {
    if (-not (Test-Path -LiteralPath $SaveDataRoot -PathType Container)) { return @() }
    if (@(Get-ChildItem -LiteralPath $SaveDataRoot -File -Force | Where-Object { $_.Name -match '^(user\d+|shared)\.dat    if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) { Write-Host "No ownership manifest found; nothing to restore."; return }
    $manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
    foreach ($item in @($manifest.Files | Sort-Object { $_.Path.Length } -Descending)) {
        $target = Get-SafeTarget ([string]$item.Path)
        if ($item.Existed) {
            $backup = Get-SafeTargetFromBackup ([string]$item.Path)
            if (Test-Path -LiteralPath $backup -PathType Leaf) {
                New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target) | Out-Null
                Copy-Item -LiteralPath $backup -Destination $target -Force
            } else { throw "Required backup is missing; refusing to discard the ownership manifest: $($item.Path)" }
        } elseif (Test-Path -LiteralPath $target -PathType Leaf) { Remove-Item -LiteralPath $target -Force }
    }
    foreach ($external in @($manifest.ExternalFiles | Where-Object { $null -ne $_ })) {
        $target = Get-SafeSaveTarget ([string]$external.Path)
        if ($external.Existed) {
            $backup = Get-SafeTargetFromBackup ([string]$external.BackupPath)
            if (Test-Path -LiteralPath $backup -PathType Leaf) {
                New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target) | Out-Null
                Copy-Item -LiteralPath $backup -Destination $target -Force
            } else {
                throw "Required save-data backup is missing; refusing to discard recovery data: $target"
            }
        } elseif (Test-Path -LiteralPath $target -PathType Leaf) {
            Remove-Item -LiteralPath $target -Force
        }
        $globalDir = Split-Path -Parent $target
        if ((Test-Path -LiteralPath $globalDir -PathType Container) -and (@(Get-ChildItem -LiteralPath $globalDir -Force).Count -eq 0)) {
            Remove-Item -LiteralPath $globalDir -Force
        }
        $moddedDir = Split-Path -Parent $globalDir
        if ((Test-Path -LiteralPath $moddedDir -PathType Container) -and (@(Get-ChildItem -LiteralPath $moddedDir -Force).Count -eq 0)) {
            Remove-Item -LiteralPath $moddedDir -Force
        }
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
$loaderRootFiles = @("winhttp.dll", "doorstop_config.ini", "BepInEx\core\BepInEx.dll")
$loaderMarkers = @((Join-Path $GameDir "winhttp.dll"),(Join-Path $GameDir "doorstop_config.ini"),(Join-Path $GameDir "BepInEx\core\BepInEx.dll"))
$loaderPresent = @($loaderMarkers | Where-Object { Test-Path -LiteralPath $_ }).Count -gt 0
$loaderComplete = @($loaderRootFiles | Where-Object { Test-Path -LiteralPath (Join-Path $GameDir $_) }).Count -eq $loaderRootFiles.Count
if ($loaderPresent -and -not $loaderComplete) { throw "A partial or non-standard BepInEx installation was detected. It will not be overwritten; repair or remove it first." }
$skipLoaderPayload = $loaderComplete
$files = @(Get-ChildItem -LiteralPath $PayloadDir -File -Recurse -Force | Sort-Object @{Expression={ if ($_.FullName -match '[\\/]_loader[\\/]') { 0 } else { 1 } }}, FullName)
if ($files.Count -eq 0) { throw "Staged payload is empty." }
$records = [Collections.Generic.List[object]]::new()
$directories = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
$externalRecords = [Collections.Generic.List[object]]::new()
New-Item -ItemType Directory -Force -Path $backupRoot | Out-Null
try {
    foreach ($file in $files) {
        $relative = (Get-RelativePathCompat $PayloadDir $file.FullName)
        if ($relative.StartsWith("_loader\", [StringComparison]::OrdinalIgnoreCase)) {
            if ($skipLoaderPayload) { continue }
            $relative = $relative.Substring(8)
        }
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
    function Set-IniSetting([string]$Text,[string]$Section,[string]$Key,[string]$Value) {
        $sectionPattern = '(?ms)^\[' + [regex]::Escape($Section) + '\]\s*\r?\n.*?(?=^\[|\z)'
        $match = [regex]::Match($Text,$sectionPattern)
        if ($match.Success) {
            $block = $match.Value
            $keyPattern = '(?m)^\s*' + [regex]::Escape($Key) + '\s*=.*$'
            if ([regex]::IsMatch($block,$keyPattern)) {
                $block = [regex]::Replace($block,$keyPattern,($Key + " = " + $Value))
            } else {
                $block = $block.TrimEnd() + [Environment]::NewLine + $Key + " = " + $Value + [Environment]::NewLine
            }
            return $Text.Substring(0,$match.Index) + $block + $Text.Substring($match.Index + $match.Length)
        }
        return $Text.TrimEnd() + [Environment]::NewLine + "[" + $Section + "]" + [Environment]::NewLine + $Key + " = " + $Value + [Environment]::NewLine
    }

    $fontRelative = "BepInEx\config\io.github.carrieforle.customfont.cfg"
    $fontConfig = Join-Path $GameDir $fontRelative
    $fontExisted = Test-Path -LiteralPath $fontConfig -PathType Leaf
    if (-not ($records | Where-Object Path -eq $fontRelative)) {
        if ($fontExisted) {
            $backup = Get-SafeTargetFromBackup $fontRelative
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $backup) | Out-Null
            Copy-Item -LiteralPath $fontConfig -Destination $backup -Force
        }
        $records.Add([pscustomobject]@{Path=$fontRelative;Existed=$fontExisted})
    }
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $fontConfig) | Out-Null
    $fontText = if ($fontExisted) { Get-Content -LiteralPath $fontConfig -Raw -Encoding UTF8 } else { "" }
    $fontText = Set-IniSetting $fontText "General" "ReplaceFontMode" "EffectedByLanguage"
    $fontText = Set-IniSetting $fontText "General" "FontScale" "0.75"
    Set-Content -LiteralPath $fontConfig -Value $fontText -Encoding UTF8

    $bepRelative = "BepInEx\config\BepInEx.cfg"
    $bepConfig = Join-Path $GameDir $bepRelative
    $bepExisted = Test-Path -LiteralPath $bepConfig -PathType Leaf
    if (-not ($records | Where-Object Path -eq $bepRelative)) {
        if ($bepExisted) {
            $backup = Get-SafeTargetFromBackup $bepRelative
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $backup) | Out-Null
            Copy-Item -LiteralPath $bepConfig -Destination $backup -Force
        }
        $records.Add([pscustomobject]@{Path=$bepRelative;Existed=$bepExisted})
    }
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $bepConfig) | Out-Null
    $bepText = if ($bepExisted) { Get-Content -LiteralPath $bepConfig -Raw -Encoding UTF8 } else { "" }
    $bepText = Set-IniSetting $bepText "Logging.Console" "Enabled" "false"
    $bepText = Set-IniSetting $bepText "Logging.Disk" "Enabled" "true"
    Set-Content -LiteralPath $bepConfig -Value $bepText -Encoding UTF8
    $saveRoots = @(Get-SaveRoots)
    if ($saveRoots.Count -eq 0) {
        Write-Warning "No existing Silksong save profile was found. The Greek language will be selected automatically after an existing save profile is detected by a later installer run; otherwise select EL once in the game's language menu."
    }
    $saveIndex = 0
    foreach ($saveRoot in $saveRoots) {
        $globalDataPath = Get-SafeSaveTarget (Join-Path $saveRoot "Modded\Global\io.github.carrieforle.customtranslation.json.dat")
        if (Test-Path -LiteralPath $globalDataPath -PathType Container) {
            throw "CustomTranslation global-data path is a directory: $globalDataPath"
        }
        $existed = Test-Path -LiteralPath $globalDataPath -PathType Leaf
        $backupRelative = "external\customtranslation-global-$saveIndex.json.dat"
        if ($existed) {
            $backup = Get-SafeTargetFromBackup $backupRelative
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $backup) | Out-Null
            Copy-Item -LiteralPath $globalDataPath -Destination $backup -Force
        }
        $externalRecords.Add([pscustomobject]@{Path=$globalDataPath;Existed=$existed;BackupPath=$backupRelative})
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $globalDataPath) | Out-Null
        if ($existed) {
            $globalData = Get-Content -LiteralPath $globalDataPath -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($null -eq $globalData -or $globalData -isnot [pscustomobject]) {
                throw "CustomTranslation global-data file is not a JSON object: $globalDataPath"
            }
            if ($globalData.PSObject.Properties.Name -contains "Language") {
                $globalData.Language = "EL"
            } else {
                $globalData | Add-Member -NotePropertyName Language -NotePropertyValue "EL"
            }
        } else {
            $globalData = [pscustomobject]@{Language="EL"}
        }
        $globalData | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $globalDataPath -Encoding UTF8
        $saveIndex++
    }

    $manifest = [pscustomobject]@{Product="Silksong Greek Language Pack";Version="0.1.0";InstalledAtUtc=[DateTime]::UtcNow.ToString("o");Files=@($records);Directories=@($directories);ExternalFiles=@($externalRecords)}
    New-Item -ItemType Directory -Force -Path $StateDir | Out-Null
    $manifest | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $manifestPath -Encoding UTF8
    Write-Host "Payload installed. Backup manifest: $manifestPath"
}
catch {
    Write-Warning "Install failed; attempting rollback. $($_.Exception.Message)"
    if ($records.Count -gt 0) {
        New-Item -ItemType Directory -Force -Path $StateDir | Out-Null
        [pscustomobject]@{Files=@($records);Directories=@($directories);ExternalFiles=@($externalRecords)} | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $manifestPath -Encoding UTF8
        Restore-Manifest
    } else { Remove-Item -LiteralPath $StateDir -Recurse -Force -ErrorAction SilentlyContinue }
    throw
}
 }).Count -gt 0) {
        return @([IO.Path]::GetFullPath($SaveDataRoot))
    }
    return @(Get-ChildItem -LiteralPath $SaveDataRoot -Directory -Force |
        Where-Object { $_.Name -match '^\d+    if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) { Write-Host "No ownership manifest found; nothing to restore."; return }
    $manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
    foreach ($item in @($manifest.Files | Sort-Object { $_.Path.Length } -Descending)) {
        $target = Get-SafeTarget ([string]$item.Path)
        if ($item.Existed) {
            $backup = Get-SafeTargetFromBackup ([string]$item.Path)
            if (Test-Path -LiteralPath $backup -PathType Leaf) {
                New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target) | Out-Null
                Copy-Item -LiteralPath $backup -Destination $target -Force
            } else { throw "Required backup is missing; refusing to discard the ownership manifest: $($item.Path)" }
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
$loaderRootFiles = @("winhttp.dll", "doorstop_config.ini", "BepInEx\core\BepInEx.dll")
$loaderMarkers = @((Join-Path $GameDir "winhttp.dll"),(Join-Path $GameDir "doorstop_config.ini"),(Join-Path $GameDir "BepInEx\core\BepInEx.dll"))
$loaderPresent = @($loaderMarkers | Where-Object { Test-Path -LiteralPath $_ }).Count -gt 0
$loaderComplete = @($loaderRootFiles | Where-Object { Test-Path -LiteralPath (Join-Path $GameDir $_) }).Count -eq $loaderRootFiles.Count
if ($loaderPresent -and -not $loaderComplete) { throw "A partial or non-standard BepInEx installation was detected. It will not be overwritten; repair or remove it first." }
$skipLoaderPayload = $loaderComplete
$files = @(Get-ChildItem -LiteralPath $PayloadDir -File -Recurse -Force | Sort-Object @{Expression={ if ($_.FullName -match '[\\/]_loader[\\/]') { 0 } else { 1 } }}, FullName)
if ($files.Count -eq 0) { throw "Staged payload is empty." }
$records = [Collections.Generic.List[object]]::new()
$directories = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
New-Item -ItemType Directory -Force -Path $backupRoot | Out-Null
try {
    foreach ($file in $files) {
        $relative = (Get-RelativePathCompat $PayloadDir $file.FullName)
        if ($relative.StartsWith("_loader\", [StringComparison]::OrdinalIgnoreCase)) {
            if ($skipLoaderPayload) { continue }
            $relative = $relative.Substring(8)
        }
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
    function Set-IniSetting([string]$Text,[string]$Section,[string]$Key,[string]$Value) {
        $sectionPattern = '(?ms)^\[' + [regex]::Escape($Section) + '\]\s*\r?\n.*?(?=^\[|\z)'
        $match = [regex]::Match($Text,$sectionPattern)
        if ($match.Success) {
            $block = $match.Value
            $keyPattern = '(?m)^\s*' + [regex]::Escape($Key) + '\s*=.*$'
            if ([regex]::IsMatch($block,$keyPattern)) {
                $block = [regex]::Replace($block,$keyPattern,($Key + " = " + $Value))
            } else {
                $block = $block.TrimEnd() + [Environment]::NewLine + $Key + " = " + $Value + [Environment]::NewLine
            }
            return $Text.Substring(0,$match.Index) + $block + $Text.Substring($match.Index + $match.Length)
        }
        return $Text.TrimEnd() + [Environment]::NewLine + "[" + $Section + "]" + [Environment]::NewLine + $Key + " = " + $Value + [Environment]::NewLine
    }

    $fontRelative = "BepInEx\config\io.github.carrieforle.customfont.cfg"
    $fontConfig = Join-Path $GameDir $fontRelative
    $fontExisted = Test-Path -LiteralPath $fontConfig -PathType Leaf
    if (-not ($records | Where-Object Path -eq $fontRelative)) {
        if ($fontExisted) {
            $backup = Get-SafeTargetFromBackup $fontRelative
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $backup) | Out-Null
            Copy-Item -LiteralPath $fontConfig -Destination $backup -Force
        }
        $records.Add([pscustomobject]@{Path=$fontRelative;Existed=$fontExisted})
    }
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $fontConfig) | Out-Null
    $fontText = if ($fontExisted) { Get-Content -LiteralPath $fontConfig -Raw -Encoding UTF8 } else { "" }
    $fontText = Set-IniSetting $fontText "General" "ReplaceFontMode" "EffectedByLanguage"
    $fontText = Set-IniSetting $fontText "General" "FontScale" "0.75"
    Set-Content -LiteralPath $fontConfig -Value $fontText -Encoding UTF8

    $bepRelative = "BepInEx\config\BepInEx.cfg"
    $bepConfig = Join-Path $GameDir $bepRelative
    $bepExisted = Test-Path -LiteralPath $bepConfig -PathType Leaf
    if (-not ($records | Where-Object Path -eq $bepRelative)) {
        if ($bepExisted) {
            $backup = Get-SafeTargetFromBackup $bepRelative
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $backup) | Out-Null
            Copy-Item -LiteralPath $bepConfig -Destination $backup -Force
        }
        $records.Add([pscustomobject]@{Path=$bepRelative;Existed=$bepExisted})
    }
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $bepConfig) | Out-Null
    $bepText = if ($bepExisted) { Get-Content -LiteralPath $bepConfig -Raw -Encoding UTF8 } else { "" }
    $bepText = Set-IniSetting $bepText "Logging.Console" "Enabled" "false"
    $bepText = Set-IniSetting $bepText "Logging.Disk" "Enabled" "true"
    Set-Content -LiteralPath $bepConfig -Value $bepText -Encoding UTF8
    $manifest = [pscustomobject]@{Product="Silksong Greek Language Pack";Version="0.1.0";InstalledAtUtc=[DateTime]::UtcNow.ToString("o");Files=@($records);Directories=@($directories)}
    New-Item -ItemType Directory -Force -Path $StateDir | Out-Null
    $manifest | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $manifestPath -Encoding UTF8
    Write-Host "Payload installed. Backup manifest: $manifestPath"
}
catch {
    Write-Warning "Install failed; attempting rollback. $($_.Exception.Message)"
    if ($records.Count -gt 0) {
        New-Item -ItemType Directory -Force -Path $StateDir | Out-Null
        [pscustomobject]@{Files=@($records);Directories=@($directories)} | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $manifestPath -Encoding UTF8
        Restore-Manifest
    } else { Remove-Item -LiteralPath $StateDir -Recurse -Force -ErrorAction SilentlyContinue }
    throw
}
 -or $_.Name -eq "default" } |
        ForEach-Object { [IO.Path]::GetFullPath($_.FullName) })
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
            } else { throw "Required backup is missing; refusing to discard the ownership manifest: $($item.Path)" }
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
$loaderRootFiles = @("winhttp.dll", "doorstop_config.ini", "BepInEx\core\BepInEx.dll")
$loaderMarkers = @((Join-Path $GameDir "winhttp.dll"),(Join-Path $GameDir "doorstop_config.ini"),(Join-Path $GameDir "BepInEx\core\BepInEx.dll"))
$loaderPresent = @($loaderMarkers | Where-Object { Test-Path -LiteralPath $_ }).Count -gt 0
$loaderComplete = @($loaderRootFiles | Where-Object { Test-Path -LiteralPath (Join-Path $GameDir $_) }).Count -eq $loaderRootFiles.Count
if ($loaderPresent -and -not $loaderComplete) { throw "A partial or non-standard BepInEx installation was detected. It will not be overwritten; repair or remove it first." }
$skipLoaderPayload = $loaderComplete
$files = @(Get-ChildItem -LiteralPath $PayloadDir -File -Recurse -Force | Sort-Object @{Expression={ if ($_.FullName -match '[\\/]_loader[\\/]') { 0 } else { 1 } }}, FullName)
if ($files.Count -eq 0) { throw "Staged payload is empty." }
$records = [Collections.Generic.List[object]]::new()
$directories = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
New-Item -ItemType Directory -Force -Path $backupRoot | Out-Null
try {
    foreach ($file in $files) {
        $relative = (Get-RelativePathCompat $PayloadDir $file.FullName)
        if ($relative.StartsWith("_loader\", [StringComparison]::OrdinalIgnoreCase)) {
            if ($skipLoaderPayload) { continue }
            $relative = $relative.Substring(8)
        }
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
    function Set-IniSetting([string]$Text,[string]$Section,[string]$Key,[string]$Value) {
        $sectionPattern = '(?ms)^\[' + [regex]::Escape($Section) + '\]\s*\r?\n.*?(?=^\[|\z)'
        $match = [regex]::Match($Text,$sectionPattern)
        if ($match.Success) {
            $block = $match.Value
            $keyPattern = '(?m)^\s*' + [regex]::Escape($Key) + '\s*=.*$'
            if ([regex]::IsMatch($block,$keyPattern)) {
                $block = [regex]::Replace($block,$keyPattern,($Key + " = " + $Value))
            } else {
                $block = $block.TrimEnd() + [Environment]::NewLine + $Key + " = " + $Value + [Environment]::NewLine
            }
            return $Text.Substring(0,$match.Index) + $block + $Text.Substring($match.Index + $match.Length)
        }
        return $Text.TrimEnd() + [Environment]::NewLine + "[" + $Section + "]" + [Environment]::NewLine + $Key + " = " + $Value + [Environment]::NewLine
    }

    $fontRelative = "BepInEx\config\io.github.carrieforle.customfont.cfg"
    $fontConfig = Join-Path $GameDir $fontRelative
    $fontExisted = Test-Path -LiteralPath $fontConfig -PathType Leaf
    if (-not ($records | Where-Object Path -eq $fontRelative)) {
        if ($fontExisted) {
            $backup = Get-SafeTargetFromBackup $fontRelative
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $backup) | Out-Null
            Copy-Item -LiteralPath $fontConfig -Destination $backup -Force
        }
        $records.Add([pscustomobject]@{Path=$fontRelative;Existed=$fontExisted})
    }
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $fontConfig) | Out-Null
    $fontText = if ($fontExisted) { Get-Content -LiteralPath $fontConfig -Raw -Encoding UTF8 } else { "" }
    $fontText = Set-IniSetting $fontText "General" "ReplaceFontMode" "EffectedByLanguage"
    $fontText = Set-IniSetting $fontText "General" "FontScale" "0.75"
    Set-Content -LiteralPath $fontConfig -Value $fontText -Encoding UTF8

    $bepRelative = "BepInEx\config\BepInEx.cfg"
    $bepConfig = Join-Path $GameDir $bepRelative
    $bepExisted = Test-Path -LiteralPath $bepConfig -PathType Leaf
    if (-not ($records | Where-Object Path -eq $bepRelative)) {
        if ($bepExisted) {
            $backup = Get-SafeTargetFromBackup $bepRelative
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $backup) | Out-Null
            Copy-Item -LiteralPath $bepConfig -Destination $backup -Force
        }
        $records.Add([pscustomobject]@{Path=$bepRelative;Existed=$bepExisted})
    }
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $bepConfig) | Out-Null
    $bepText = if ($bepExisted) { Get-Content -LiteralPath $bepConfig -Raw -Encoding UTF8 } else { "" }
    $bepText = Set-IniSetting $bepText "Logging.Console" "Enabled" "false"
    $bepText = Set-IniSetting $bepText "Logging.Disk" "Enabled" "true"
    Set-Content -LiteralPath $bepConfig -Value $bepText -Encoding UTF8
    $manifest = [pscustomobject]@{Product="Silksong Greek Language Pack";Version="0.1.0";InstalledAtUtc=[DateTime]::UtcNow.ToString("o");Files=@($records);Directories=@($directories)}
    New-Item -ItemType Directory -Force -Path $StateDir | Out-Null
    $manifest | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $manifestPath -Encoding UTF8
    Write-Host "Payload installed. Backup manifest: $manifestPath"
}
catch {
    Write-Warning "Install failed; attempting rollback. $($_.Exception.Message)"
    if ($records.Count -gt 0) {
        New-Item -ItemType Directory -Force -Path $StateDir | Out-Null
        [pscustomobject]@{Files=@($records);Directories=@($directories)} | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $manifestPath -Encoding UTF8
        Restore-Manifest
    } else { Remove-Item -LiteralPath $StateDir -Recurse -Force -ErrorAction SilentlyContinue }
    throw
}
