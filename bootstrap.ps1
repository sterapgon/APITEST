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
