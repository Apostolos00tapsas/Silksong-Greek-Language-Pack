[CmdletBinding()]
param(
    [string]$RepositoryRoot = (Split-Path -Parent $PSScriptRoot),
    [string]$PayloadDirectory = (Join-Path (Split-Path -Parent $PSScriptRoot) "build\payload"),
    [string]$OutputDirectory = (Join-Path (Split-Path -Parent $PSScriptRoot) "dist")
)
$ErrorActionPreference = "Stop"
$managerRoot = Join-Path $RepositoryRoot "manager"
$resourceRoot = Join-Path $managerRoot "Resources"
$publishRoot = Join-Path $OutputDirectory "manager-publish"
if (-not (Test-Path -LiteralPath (Join-Path $PayloadDirectory "BepInEx\plugins\CarrieForle-CustomTranslation\translation\EL\entry.json") -PathType Leaf)) { throw "The staged Greek translation payload is incomplete." }
if (-not (Test-Path -LiteralPath (Join-Path $PSScriptRoot "Deploy-Payload.ps1") -PathType Leaf)) { throw "Deploy-Payload.ps1 was not found." }
$wallpaper = Join-Path $managerRoot "assets\silksong-wallpaper.jpg"
if (-not (Test-Path -LiteralPath $wallpaper -PathType Leaf)) { throw "The Silksong manager wallpaper is missing: $wallpaper" }
if (Test-Path -LiteralPath $resourceRoot) { Remove-Item -LiteralPath $resourceRoot -Recurse -Force }
New-Item -ItemType Directory -Force -Path $resourceRoot,$OutputDirectory | Out-Null
Copy-Item -LiteralPath (Join-Path $PSScriptRoot "Deploy-Payload.ps1") -Destination (Join-Path $resourceRoot "Deploy-Payload.ps1")
Copy-Item -LiteralPath $wallpaper -Destination (Join-Path $resourceRoot "silksong-wallpaper.jpg")
$payloadZip = Join-Path $resourceRoot "payload.zip"
Add-Type -AssemblyName System.IO.Compression.FileSystem
[IO.Compression.ZipFile]::CreateFromDirectory($PayloadDirectory, $payloadZip, [IO.Compression.CompressionLevel]::Optimal, $false)
try {
    dotnet publish (Join-Path $managerRoot "SilksongGreekManager.csproj") -c Release -r win-x64 --self-contained true -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true -p:EnableCompressionInSingleFile=true -o $publishRoot
    if ($LASTEXITCODE -ne 0) { throw "dotnet publish failed with exit code $LASTEXITCODE." }
    $managerExe = Join-Path $publishRoot "Silksong-Greek-Manager.exe"
    if (-not (Test-Path -LiteralPath $managerExe -PathType Leaf)) { throw "Manager executable was not produced: $managerExe" }
    Copy-Item -LiteralPath $managerExe -Destination (Join-Path $OutputDirectory "Silksong-Greek-Manager.exe") -Force
    Write-Host "Desktop manager built successfully."
}
finally {
    if (Test-Path -LiteralPath $resourceRoot) { Remove-Item -LiteralPath $resourceRoot -Recurse -Force }
}