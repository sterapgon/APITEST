param(
    [ValidateSet('uat','prod')]
    [string]$Env,
    # Backward compatible targets kept; added new canonical targets
    [ValidateSet('after_process','after_process_1700','transfer00','transfer17','consider','rd_pp06','transfer1700','transfer2359')]
    [string]$Target,
    [string]$LogLevel = 'INFO'
)

$ErrorActionPreference = 'Stop'

# Resolve repo root
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $scriptDir '..')).Path
Set-Location $root

# Optional venv
$venvActivate = Join-Path $root "venv\Scripts\Activate.ps1"
if (Test-Path $venvActivate) { . $venvActivate }

function Get-RobotCommand {
    if (Get-Command robot -ErrorAction SilentlyContinue) { return @{ Exe = 'robot'; BaseArgs = @() } }
    elseif (Get-Command python -ErrorAction SilentlyContinue) { return @{ Exe = 'python'; BaseArgs = @('-m','robot') } }
    else { return $null }
}

function Invoke-RunSuite {
    param(
        [Parameter(Mandatory=$true)][string]$SuitePath,
        [Parameter(Mandatory=$true)][string]$Sub
    )
    if (-not (Test-Path $SuitePath)) { Write-Error "Suite path not found: $SuitePath"; return 2 }

    $ts = Get-Date -Format yyyyMMdd_HHmmss
    $date = Get-Date -Format yyyyMMdd
    $resultsBase = if ($Env -eq 'uat') { 'results_uat' } else { 'results' }
    $outDir = Join-Path $root (Join-Path $resultsBase (Join-Path $ts $Sub))
    New-Item -ItemType Directory -Force -Path $outDir | Out-Null

    $consoleDir = Join-Path $root (Join-Path 'console_logs' (Join-Path $Env $Sub))
    New-Item -ItemType Directory -Force -Path $consoleDir | Out-Null
    $consoleLog = Join-Path $consoleDir ("console_" + $ts + ".txt")

    $cmd = Get-RobotCommand
    if (-not $cmd) { Write-Error "Neither 'robot' nor 'python' found in PATH."; return 1 }

    $argsList = @()
    if ($cmd['BaseArgs']) { $argsList += $cmd['BaseArgs'] }
    $argsList += @('-v', "ENV_NAME:$Env", '--loglevel', $LogLevel, '-d', $outDir, $SuitePath)

    Write-Host ("[{0}] Running: {1} {2}" -f (Get-Date -Format o), $cmd['Exe'], ($argsList -join ' '))
    $transcript = $false
    try {
        Start-Transcript -Path $consoleLog -Append -Force | Out-Null
        $transcript = $true
    } catch {}
    & $cmd['Exe'] $argsList
    if ($transcript) {
        try { Stop-Transcript | Out-Null } catch {}
    }
    $code = $LASTEXITCODE
    Write-Host ("[{0}] Finished with exit code: {1}" -f (Get-Date -Format o), $code)
    Write-Host ("Robot log: " + (Join-Path $outDir 'log.html'))
    Write-Host ("Console log: " + $consoleLog)

    try {
        $unifiedDir = Join-Path $root (Join-Path 'log_data/all' (Join-Path $date $Sub))
        New-Item -ItemType Directory -Force -Path $unifiedDir | Out-Null
        Copy-Item -Path $consoleLog -Destination (Join-Path $unifiedDir (Split-Path $consoleLog -Leaf)) -Force
    } catch {}

    return $code
}

$exit = 0
switch ($Target) {
    # New canonical targets
    'consider'      { $exit = Invoke-RunSuite -SuitePath 'suites/consider/JobUpdateConsiderProcessAt1715.robot' -Sub 'consider' }
    'rd_pp06'       { $exit = Invoke-RunSuite -SuitePath 'suites/rd-vatintra-pp06-service/rd-vatintra-pp06-service.robot' -Sub 'rd_vatintra_pp06_service' }
    'transfer1700'  { $exit = Invoke-RunSuite -SuitePath 'suites/transfer/jobTransferDataInternetOn1700.robot' -Sub 'transfer_17' }
    'transfer2359'  { $exit = Invoke-RunSuite -SuitePath 'suites/transfer/jobTransferDataInternetOn2359.robot' -Sub 'transfer_00' }

    # Backward-compatible aliases
    'transfer17'    { $exit = Invoke-RunSuite -SuitePath 'suites/transfer/jobTransferDataInternetOn1700.robot' -Sub 'transfer_17' }
    'transfer00'    { $exit = Invoke-RunSuite -SuitePath 'suites/transfer/jobTransferDataInternetOn2359.robot' -Sub 'transfer_00' }

    # After-process: enforce VAT then SBT sequentially
    'after_process' {
        $c1 = Invoke-RunSuite -SuitePath 'suites/after_process/JobUpdateDataAfterProcessOn0300_VAT.robot' -Sub 'after_process_vat'
        if ($c1 -ne 0) { $exit = $c1; break }
        $c2 = Invoke-RunSuite -SuitePath 'suites/after_process/JobUpdateDataAfterProcessOn0300_SBT.robot' -Sub 'after_process_sbt'
        $exit = $c2
    }
    # Historical target name that actually maps to the "consider" flow
    'after_process_1700' {
        $exit = Invoke-RunSuite -SuitePath 'suites/consider/JobUpdateConsiderProcessAt1715.robot' -Sub 'after_process_1700'
    }
}

exit $exit
