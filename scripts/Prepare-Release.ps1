[CmdletBinding()]
param([string]$RepositoryRoot = (Split-Path -Parent $PSScriptRoot),[string]$OutputDirectory = (Join-Path (Split-Path -Parent $PSScriptRoot) "build\payload"))
$ErrorActionPreference = "Stop"
$translationSource = Join-Path $RepositoryRoot "payload\translation\EL"
$required = @((Join-Path $translationSource "entry.json"),(Join-Path $translationSource "metadata.json"),(Join-Path $translationSource "assets\text.ttf"),(Join-Path $translationSource "assets\title.ttf"))
$missing = @($required | Where-Object { -not (Test-Path -LiteralPath $_ -PathType Leaf) })
if ($missing.Count -gt 0) { throw ("Greek release payload is incomplete. Missing: " + ($missing -join "; ")) }
$null = Get-Content -LiteralPath (Join-Path $translationSource "entry.json") -Raw -Encoding UTF8 | ConvertFrom-Json
$metadata = Get-Content -LiteralPath (Join-Path $translationSource "metadata.json") -Raw -Encoding UTF8 | ConvertFrom-Json
if ($metadata.Language -ne "EL") { throw "metadata.json must declare Language=EL." }
if (Test-Path $OutputDirectory) { Remove-Item $OutputDirectory -Recurse -Force }
New-Item -ItemType Directory -Force -Path $OutputDirectory | Out-Null
Copy-Item -LiteralPath $translationSource -Destination (Join-Path $OutputDirectory "translation") -Recurse
$forbidden = @("entry_org.json","inspect_silksong_json.py","Hollow Knight Silksong.exe","UnityPlayer.dll")
foreach ($name in $forbidden) { if (Get-ChildItem -LiteralPath $OutputDirectory -Recurse -File | Where-Object Name -eq $name) { throw "Forbidden file found in release payload: $name" } }
Write-Host "Greek translation payload validated and staged."
