$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$dll = Join-Path $projectRoot 'bin\Release\net8.0-windows\NeonDriveTokyo.dll'
if (-not (Test-Path $dll)) { throw "Build output not found: $dll. Run dotnet build -c Release first." }

& dotnet $dll --self-check
if ($LASTEXITCODE -ne 0) { throw 'Game self-check failed.' }

$capture = Join-Path $projectRoot 'artifacts\smoke-capture.png'
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $capture) | Out-Null
& dotnet $dll --capture $capture
if ($LASTEXITCODE -ne 0) { throw 'Game renderer capture failed.' }
if (-not (Test-Path $capture)) { throw 'Game renderer did not create its PNG capture.' }
$signature = [System.IO.File]::ReadAllBytes($capture)[0..7]
$expected = [byte[]](137, 80, 78, 71, 13, 10, 26, 10)
if (-not [Linq.Enumerable]::SequenceEqual([byte[]]$signature, $expected)) { throw 'Renderer output is not a PNG image.' }
Write-Host "Game smoke check passed; rendered $capture"
