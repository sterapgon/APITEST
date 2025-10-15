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
