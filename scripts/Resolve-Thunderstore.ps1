[CmdletBinding()]
param([Parameter(Mandatory=$true)][string]$Destination,[string]$Community = "hollow-knight-silksong")
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$apiBase = "https://thunderstore.io/api/experimental/package"
New-Item -ItemType Directory -Force -Path $Destination | Out-Null
$cache = Join-Path $Destination ".cache"
New-Item -ItemType Directory -Force -Path $cache | Out-Null

# Versions verified in the developer working Silksong installation.
$roots = @("CarrieForle-CustomTranslation-0.2.0","CarrieForle-CustomFont-0.1.1","silksong_modding-I18N-1.0.3","silksong_modding-ModMenu-1.0.0","silksong_modding-DataManager-1.2.2","silksong_modding-UnityHelper-1.2.0")
$queue = [System.Collections.Generic.Queue[string]]::new()
$roots | ForEach-Object { $queue.Enqueue($_) }
$resolved = @{}
while ($queue.Count -gt 0) {
  $spec = $queue.Dequeue()
  if ($resolved.ContainsKey($spec)) { continue }
  $parts = $spec -split "-", 3
  if ($parts.Count -ne 3) { throw "Invalid Thunderstore dependency string: $spec" }
  $namespace, $name, $version = $parts
  $metadataUrl = "$apiBase/$namespace/$name/$version/"
  Write-Host "Resolving $spec"
  $metadata = Invoke-RestMethod -Uri $metadataUrl -Headers @{ "User-Agent" = "SilksongGreekLanguagePack/0.1" }
  if (-not $metadata.download_url) { throw "Thunderstore metadata has no download_url for $spec" }
  $safeName = $spec -replace "[^A-Za-z0-9._-]", "_"
  $archive = Join-Path $cache ($safeName + ".zip")
  Invoke-WebRequest -Uri $metadata.download_url -OutFile $archive -Headers @{ "User-Agent" = "SilksongGreekLanguagePack/0.1" }
  if ((Get-Item $archive).Length -lt 1000) { throw "Downloaded archive looks incomplete: $spec" }
  $actualHash = (Get-FileHash -Path $archive -Algorithm SHA256).Hash.ToLowerInvariant()
  if ($metadata.zipmap -and $metadata.zipmap.sha256 -and $actualHash -ne $metadata.zipmap.sha256.ToLowerInvariant()) { throw "SHA256 mismatch for $spec" }
  $extract = Join-Path $cache ($safeName + "_unpacked")
  if (Test-Path $extract) { Remove-Item $extract -Recurse -Force }
  Expand-Archive -LiteralPath $archive -DestinationPath $extract -Force
  $manifestPath = Join-Path $extract "manifest.json"
  if (-not (Test-Path $manifestPath)) { throw "Package manifest missing from $spec" }
  $manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
  if ($manifest.name -ne $name -or $manifest.version_number -ne $version) { throw "Package identity mismatch for $spec" }
  $packageDir = Join-Path $Destination "$namespace-$name"
  if (Test-Path $packageDir) { Remove-Item $packageDir -Recurse -Force }
  New-Item -ItemType Directory -Force -Path $packageDir | Out-Null
  Get-ChildItem -LiteralPath $extract -Force | Where-Object { $_.Name -notin @("manifest.json","README.md","CHANGELOG.md","icon.png") } | Copy-Item -Destination $packageDir -Recurse -Force
  $resolved[$spec] = [ordered]@{ package=$spec; source=$metadata.package_url; download=$metadata.download_url; sha256=$actualHash }
  foreach ($dependency in @($manifest.dependencies)) { if ($dependency -and -not $resolved.ContainsKey($dependency)) { $queue.Enqueue([string]$dependency) } }
}
$resolved.Values | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $Destination "THIRD-PARTY-MANIFEST.json") -Encoding UTF8
Write-Host "Resolved and extracted $($resolved.Count) Thunderstore packages."