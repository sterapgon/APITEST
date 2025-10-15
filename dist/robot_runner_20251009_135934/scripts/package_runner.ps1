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
$distRoot = Join-Path $root $OutDir
$stageRoot = Join-Path $distRoot $stageName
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
$scriptItems = Get-ChildItem -Path (Join-Path $root 'scripts') -File
foreach ($item in $scriptItems) {
  Copy-Item -Path $item.FullName -Destination $stageScripts -Force
}

# Include full tools directory (e.g., rclone binary)
if (Test-Path (Join-Path $root 'tools')) {
  Copy-Dir -Src (Join-Path $root 'tools') -Dst (Join-Path $stageRoot 'tools')
}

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

$script:NeedsVenvRebuild = $ForceRecreate.IsPresent

function Test-PythonCandidate {
  param(
    [string]$Cmd,
    [string[]]$Args
  )
  $invokeArgs = @()
  if ($Args) { $invokeArgs += $Args }
  $invokeArgs += '--version'
  try {
    $output = & $Cmd @invokeArgs 2>$null
  } catch {
    return $null
  }
  if ($LASTEXITCODE -ne 0) { return $null }
  if (-not $output) { return $null }
  $match = [regex]::Match($output, '([0-9]+)\.([0-9]+)\.([0-9]+)')
  if (-not $match.Success) { return $null }
  $major = [int]$match.Groups[1].Value
  $minor = [int]$match.Groups[2].Value
  if ($major -lt 3 -or ($major -eq 3 -and $minor -lt 10)) { return $null }
  return [pscustomobject]@{
    Cmd     = $Cmd
    Args    = $Args
    Version = $match.Value
  }
}

function Find-Python {
  $venvPython = Join-Path $here '.venv\Scripts\python.exe'
  if (Test-Path $venvPython) {
    $candidate = Test-PythonCandidate -Cmd $venvPython -Args @()
    if ($candidate) { return $candidate }
    Write-Warning 'Existing virtual environment is not usable and will be recreated.'
    $script:NeedsVenvRebuild = $true
  }

  $candidates = @(
    @{ Cmd = 'python'; Args = @() },
    @{ Cmd = 'py'; Args = @('-3.10') },
    @{ Cmd = 'py'; Args = @('-3') }
  )

  foreach ($c in $candidates) {
    $candidate = Test-PythonCandidate -Cmd $c.Cmd -Args $c.Args
    if ($candidate) { return $candidate }
  }

  throw 'Python 3.10+ not found. Install Python and make sure it is on PATH.'
}

$pyInfo = Find-Python
Write-Host ("Using Python {0} via '{1} {2}'" -f $pyInfo.Version, $pyInfo.Cmd, ($pyInfo.Args -join ' ')).Trim() -ForegroundColor Cyan

$venv = Join-Path $here '.venv'
if ($script:NeedsVenvRebuild -and (Test-Path $venv)) {
  Write-Host 'Removing existing virtual environment...' -ForegroundColor Yellow
  Remove-Item -Recurse -Force $venv
}
if (-not (Test-Path $venv)) {
  Write-Host 'Creating virtual environment...' -ForegroundColor Cyan
  $invokeArgs = @()
  if ($pyInfo.Args) { $invokeArgs += $pyInfo.Args }
  $invokeArgs += '-m'
  $invokeArgs += 'venv'
  $invokeArgs += $venv
  & $pyInfo.Cmd @invokeArgs
  if ($LASTEXITCODE -ne 0) { throw 'Failed to create virtual environment.' }
}

$pip = Join-Path $venv 'Scripts\pip.exe'
if (-not (Test-Path $pip)) { throw 'pip not found in virtual environment.' }

if (Test-Path (Join-Path $here 'requirements.txt')) {
  Write-Host 'Installing requirements...' -ForegroundColor Cyan
  & $pip install -r requirements.txt
} else {
  Write-Host 'requirements.txt not found; installing base Robot packages...' -ForegroundColor Cyan
  & $pip install robotframework robotframework-requests
}

# Create a robot.cmd shim in package root so launchers that call 'robot' just work
$shim = Join-Path $here 'robot.cmd'
$cmdLines = @(
  '@echo off'
  '"%~dp0.venv\Scripts\python.exe" -m robot %*'
)
Set-Content -Path $shim -Value $cmdLines -Encoding ASCII
Write-Host 'Bootstrap complete. Use the .bat under scripts\ to run suites.' -ForegroundColor Green
'@
Set-Content -Path (Join-Path $stageRoot 'bootstrap.ps1') -Value $bootstrap -Encoding UTF8

# 5) Add a quick README
$readme = @"
Robot Runner Package

Usage:
1) Open PowerShell here and run:
   powershell -ExecutionPolicy Bypass -File .\bootstrap.ps1
   (first time only; creates .venv and installs dependencies)
   - For a full environment check (LINE OA / rclone), you can instead run:
     .\scripts\setup_new_machine.bat
     which wraps the same bootstrap logic and extra validations.
2) Run a launcher under .\scripts\, e.g.:
   .\scripts\PROD_transfer_(1700).bat

Notes:
- Launchers cd into the package root before invoking 'robot'.
- A shim 'robot.cmd' is created so PATH changes are not required.
- To reinstall deps: powershell -File .\bootstrap.ps1 -ForceRecreate
"@
Set-Content -Path (Join-Path $stageRoot 'README_RUN.txt') -Value $readme -Encoding UTF8

# 6) Zip the package
New-Item -ItemType Directory -Force -Path $distRoot | Out-Null
$zipPath = Join-Path $distRoot ($stageName + '.zip')
if (Test-Path $zipPath) { Remove-Item $zipPath -Force }
Add-Type -AssemblyName 'System.IO.Compression.FileSystem'
[System.IO.Compression.ZipFile]::CreateFromDirectory($stageRoot, $zipPath)

Write-Host "Package created: $zipPath" -ForegroundColor Green
exit 0
