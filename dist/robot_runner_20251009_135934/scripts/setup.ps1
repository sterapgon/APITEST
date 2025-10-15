param(
    [switch]$SkipDryRun,
    [switch]$RecreateVenv
)

$ErrorActionPreference = 'Stop'

# Resolve repo root (parent of scripts)
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $scriptDir '..')).Path
Set-Location $root

Write-Host "Repo root: $root"

# Ensure Python is available
try {
    $pyVer = & python --version 2>$null
    if (-not $pyVer) { throw 'python not found' }
    Write-Host "Python: $pyVer"
} catch {
    Write-Error "Python is not installed or not in PATH. Please install Python 3.x first."
    exit 1
}

$venvPath = Join-Path $root 'venv'
if ($RecreateVenv -and (Test-Path $venvPath)) {
    Write-Host "Removing existing venv ..."
    Remove-Item -Recurse -Force $venvPath
}

if (-not (Test-Path $venvPath)) {
    Write-Host "Creating virtual environment ..."
    & python -m venv $venvPath
}

# Activate venv
$activate = Join-Path $venvPath 'Scripts\Activate.ps1'
. $activate

Write-Host "Upgrading pip ..."
& python -m pip install -U pip

if (Test-Path (Join-Path $root 'requirements.txt')) {
    Write-Host "Installing dependencies from requirements.txt ..."
    & pip install -r requirements.txt
} else {
    Write-Host "Installing minimal dependencies (robotframework, robotframework-requests) ..."
    & pip install robotframework robotframework-requests
}

Write-Host "Robot version:"
& robot --version

if (-not $SkipDryRun) {
    Write-Host "Running dry-run checks (UAT) ..."
    & robot --dryrun -v ENV_NAME:uat suites/after_process | Out-Host
    if (Test-Path 'suites/transfer/00.00_VATSBT_TRANFER_subsuite.robot') {
        & robot --dryrun -v ENV_NAME:uat suites/transfer/00.00_VATSBT_TRANFER_subsuite.robot | Out-Host
    }
    if (Test-Path 'suites/transfer/17.00_VATSBT_TRANFER_SERVICES.robot') {
        & robot --dryrun -v ENV_NAME:uat suites/transfer/17.00_VATSBT_TRANFER_SERVICES.robot | Out-Host
    }
    Write-Host "Running dry-run checks (PROD) ..."
    & robot --dryrun -v ENV_NAME:prod suites/after_process | Out-Host
    if (Test-Path 'suites/transfer/00.00_VATSBT_TRANFER_subsuite.robot') {
        & robot --dryrun -v ENV_NAME:prod suites/transfer/00.00_VATSBT_TRANFER_subsuite.robot | Out-Host
    }
    if (Test-Path 'suites/transfer/17.00_VATSBT_TRANFER_SERVICES.robot') {
        & robot --dryrun -v ENV_NAME:prod suites/transfer/17.00_VATSBT_TRANFER_SERVICES.robot | Out-Host
    }
}

Write-Host "Setup complete. You can now run the .bat launchers under scripts/."
exit 0

