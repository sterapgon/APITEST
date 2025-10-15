param(
  [string]$OutDir = 'dist',
  [switch]$IncludeUAT
)

$ErrorActionPreference = 'Stop'

# Resolve repo root
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $scriptDir '..')).Path
Set-Location $root

# Prepare staging
$ts = Get-Date -Format yyyyMMdd_HHmmss
$stageName = "robot_runner_$ts"
$stageRoot = Join-Path $root (Join-Path $OutDir $stageName)
New-Item -ItemType Directory -Force -Path $stageRoot | Out-Null

function Copy-Dir {
  param([string]$Src,[string]$Dst)
  if (-not (Test-Path $Src)) { return }
  New-Item -ItemType Directory -Force -Path $Dst | Out-Null
  Copy-Item -Path (Join-Path $Src '*') -Destination $Dst -Recurse -Force -ErrorAction Stop
}

# 1) Copy suites and data (test assets)
Copy-Dir -Src (Join-Path $root 'suites') -Dst (Join-Path $stageRoot 'suites')
Copy-Dir -Src (Join-Path $root 'data')   -Dst (Join-Path $stageRoot 'data')

# 2) Copy selected scripts: only .bat launchers needed for users
$stageScripts = Join-Path $stageRoot 'scripts'
New-Item -ItemType Directory -Force -Path $stageScripts | Out-Null
$batFiles = Get-ChildItem -Path (Join-Path $root 'scripts') -File -Filter '*.bat' | Select-Object -ExpandProperty FullName
foreach ($bf in $batFiles) { Copy-Item -Path $bf -Destination $stageScripts -Force }

# Optionally include UAT/PROD both (by default includes all .bat present already)

# 3) requirements + minimal helpers
if (Test-Path (Join-Path $root 'requirements.txt')) {
  Copy-Item -Path (Join-Path $root 'requirements.txt') -Destination (Join-Path $stageRoot 'requirements.txt') -Force
}

# 4) Write bootstrap.ps1 to create venv and install deps
$bootstrap = @'
param(
  [switch]$ForceRecreate
)
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $here

# Find Python
function Get-Python {
  if (Get-Command python -ErrorAction SilentlyContinue) { return 'python' }
  if (Get-Command py -ErrorAction SilentlyContinue) { return 'py -3' }
  throw 'Python 3 is required but not found in PATH.'
}

$py = Get-Python
$venv = Join-Path $here '.venv'
if ($ForceRecreate -and (Test-Path $venv)) { Remove-Item -Recurse -Force $venv }
if (-not (Test-Path $venv)) {
  Write-Host "Creating venv..."
  & $py -m venv $venv
}

$pip = Join-Path $venv 'Scripts\pip.exe'
$pythonExe = Join-Path $venv 'Scripts\python.exe'
if (-not (Test-Path $pip)) { throw 'Failed to create venv (pip missing).' }

if (Test-Path (Join-Path $here 'requirements.txt')) {
  Write-Host "Installing requirements..."
  & $pip install -r requirements.txt
} else {
  Write-Host "requirements.txt not found; installing Robot basics..."
  & $pip install robotframework robotframework-requests
}

# Create a robot.cmd shim in package root so launchers that call 'robot' just work
$shim = Join-Path $here 'robot.cmd'
$cmdLines = @(
  '@echo off'
  '"%~dp0.venv\Scripts\python.exe" -m robot %*'
)
Set-Content -Path $shim -Value $cmdLines -Encoding ASCII
Write-Host "Bootstrap complete. Use the .bat under scripts/ to run suites." -ForegroundColor Green
'@
Set-Content -Path (Join-Path $stageRoot 'bootstrap.ps1') -Value $bootstrap -Encoding UTF8

# 5) Add a quick README
$readme = @"
Robot Runner Package

Usage:
1) Open PowerShell here and run:
   powershell -ExecutionPolicy Bypass -File .\bootstrap.ps1
   (first time only; creates .venv and installs dependencies)
2) Run a launcher under .\scripts\, e.g.:
   .\scripts\PROD_transfer_(1700).bat

Notes:
- Launchers cd into the package root before invoking 'robot'.
- A shim 'robot.cmd' is created so PATH changes are not required.
- To reinstall deps: powershell -File .\bootstrap.ps1 -ForceRecreate
"@
Set-Content -Path (Join-Path $stageRoot 'README_RUN.txt') -Value $readme -Encoding UTF8

# 6) Zip the package
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$zipPath = Join-Path $OutDir ($stageName + '.zip')
if (Test-Path $zipPath) { Remove-Item $zipPath -Force }
Add-Type -AssemblyName 'System.IO.Compression.FileSystem'
[System.IO.Compression.ZipFile]::CreateFromDirectory($stageRoot, $zipPath)

Write-Host "Package created: $zipPath" -ForegroundColor Green
exit 0
