[CmdletBinding()]
param([Parameter(Mandatory=$true)][string]$Destination,[string]$Community = "hollow-knight-silksong")
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$apiBase = "https://thunderstore.io/api/experimental/package"
New-Item -ItemType Directory -Force -Path $Destination | Out-Null
$cache = Join-Path $Destination ".cache"
New-Item -ItemType Directory -Force -Path $cache | Out-Null
Get-ChildItem -LiteralPath $Destination -Force | Where-Object Name -ne ".cache" | Remove-Item -Recurse -Force

# These versions were verified together in the developer's working Silksong install.
# Explicit root pins take precedence over older transitive dependency declarations.
$roots = @(
  "CarrieForle-CustomTranslation-0.2.0",
  "CarrieForle-CustomFont-0.1.1",
  "silksong_modding-I18N-1.0.3",
  "silksong_modding-ModMenu-1.0.0",
  "silksong_modding-DataManager-1.2.2",
  "silksong_modding-UnityHelper-1.2.0",
  # Loader and transitive libraries observed in the known-good local setup.
  # Keep these pinned so a clean install is deterministic.
  "silksong_modding-BepInExPack_Silksong-1.0.3",
  "MonoDetour-MonoDetour_BepInEx_5-0.7.5",
  "MonoDetour-MonoDetour-0.7.5",
  "SFGrenade-WavLib-1.1.1"
)

function Parse-PackageSpec([string]$Spec) {
  $parts = $Spec -split "-", 3
  if ($parts.Count -ne 3) { throw "Invalid Thunderstore dependency string: $Spec" }
  $namespace = $parts[0]
  $name = $parts[1]
  $version = $parts[2]
  # Older packages still declare the deprecated BepInEx namespace. Resolve
  # those requests to the maintained Silksong-specific pack pinned above.
  if ($namespace -eq "BepInEx" -and $name -in @("BepInExPack_Silksong","BepInExPack")) {
    $namespace = "silksong_modding"
    $name = "BepInExPack_Silksong"
    $version = "1.0.3"
  }
  return [pscustomobject]@{
    Namespace = $namespace
    Name = $name
    Version = $version
    Key = "$namespace-$name"
  }
}

$rootPins = @{}
foreach ($root in $roots) {
  $parsed = Parse-PackageSpec $root
  if ($rootPins.ContainsKey($parsed.Key) -and $rootPins[$parsed.Key] -ne $root) {
    throw "Conflicting explicit root pins for $($parsed.Key)"
  }
  $rootPins[$parsed.Key] = $root
}

$queue = [System.Collections.Generic.Queue[string]]::new()
$roots | ForEach-Object { $queue.Enqueue($_) }
$resolved = @{}
$selectedByPackage = @{}

while ($queue.Count -gt 0) {
  $spec = $queue.Dequeue()
  $parsed = Parse-PackageSpec $spec
  $namespace, $name, $version = $parsed.Namespace, $parsed.Name, $parsed.Version
  $packageKey = $parsed.Key

  if ($rootPins.ContainsKey($packageKey) -and $rootPins[$packageKey] -ne $spec) {
    Write-Host "Using tested root pin $($rootPins[$packageKey]); skipping older/different transitive request $spec"
    continue
  }
  if ($resolved.ContainsKey($spec)) { continue }
  if ($selectedByPackage.ContainsKey($packageKey) -and $selectedByPackage[$packageKey] -ne $spec) {
    throw "Dependency version conflict for ${packageKey}: $($selectedByPackage[$packageKey]) versus $spec. Add a tested explicit root pin or reconcile the package set."
  }
  $selectedByPackage[$packageKey] = $spec

  $metadataUrl = "$apiBase/$namespace/$name/$version/"
  Write-Host "Resolving $spec"
  $metadata = Invoke-RestMethod -Uri $metadataUrl -Headers @{ "User-Agent" = "SilksongGreekLanguagePack/0.1" }
  if (-not $metadata.download_url) { throw "Thunderstore metadata has no download_url for $spec" }

  $safeName = $spec -replace "[^A-Za-z0-9._-]", "_"
  $archive = Join-Path $cache ($safeName + ".zip")
  Invoke-WebRequest -Uri $metadata.download_url -OutFile $archive -Headers @{ "User-Agent" = "SilksongGreekLanguagePack/0.1" }
  if ((Get-Item $archive).Length -lt 1000) { throw "Downloaded archive looks incomplete: $spec" }

  $actualHash = (Get-FileHash -Path $archive -Algorithm SHA256).Hash.ToLowerInvariant()
  $expectedHash = $null
  if ($metadata.zipmap -and $metadata.zipmap.sha256) { $expectedHash = [string]$metadata.zipmap.sha256 }
  elseif ($metadata.sha256) { $expectedHash = [string]$metadata.sha256 }
  if ($expectedHash -and $actualHash -ne $expectedHash.ToLowerInvariant()) {
    throw "SHA256 mismatch for $spec"
  }

  $extract = Join-Path $cache ($safeName + "_unpacked")
  if (Test-Path $extract) { Remove-Item $extract -Recurse -Force }
  Expand-Archive -LiteralPath $archive -DestinationPath $extract -Force
  $manifestPath = Join-Path $extract "manifest.json"
  if (-not (Test-Path $manifestPath)) { throw "Package manifest missing from $spec" }
  $manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
  if ($manifest.name -ne $name -or $manifest.version_number -ne $version) {
    throw "Package identity mismatch for $spec"
  }

  # Keep each resolved archive's payload separate here. A later staging step
  # must map the archive's actual paths into the game root / BepInEx/plugins.
  $packageDir = Join-Path $Destination "$namespace-$name"
  if (Test-Path $packageDir) { Remove-Item $packageDir -Recurse -Force }
  New-Item -ItemType Directory -Force -Path $packageDir | Out-Null
  Get-ChildItem -LiteralPath $extract -Force |
    Where-Object { $_.Name -notin @("manifest.json","README.md","CHANGELOG.md","icon.png") } |
    Copy-Item -Destination $packageDir -Recurse -Force
  Copy-Item -LiteralPath $manifestPath -Destination (Join-Path $packageDir "THUNDERSTORE-MANIFEST.json") -Force
  $readmePath = Join-Path $extract "README.md"
  if (Test-Path -LiteralPath $readmePath -PathType Leaf) {
    Copy-Item -LiteralPath $readmePath -Destination (Join-Path $packageDir "THUNDERSTORE-README.md") -Force
  }

  $resolved[$spec] = [ordered]@{
    package = $spec
    source = if ($metadata.package_url) { $metadata.package_url } elseif ($metadata.website_url) { $metadata.website_url } else { "https://thunderstore.io/c/$Community/p/$namespace/$name/$version/" }
    download = $metadata.download_url
    sha256 = $actualHash
  }

  foreach ($dependency in @($manifest.dependencies)) {
    if ($dependency) { $queue.Enqueue([string]$dependency) }
  }
}

$resolved.Values | ConvertTo-Json -Depth 8 |
  Set-Content -LiteralPath (Join-Path $Destination "THIRD-PARTY-MANIFEST.json") -Encoding UTF8
Write-Host "Resolved and extracted $($resolved.Count) Thunderstore packages."
Write-Warning "Package archives are extracted separately, not yet staged into the game directory. Do not feed this directory directly to the installer."
