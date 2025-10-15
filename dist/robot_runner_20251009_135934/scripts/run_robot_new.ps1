param(
    [ValidateSet('uat','prod')]
    [string]$Env = 'uat',
    [ValidateSet('consider','rd_pp06','after_process','transfer1700','transfer2359','transfer_all','all')]
    [string]$Target = 'all',
    [string]$LogLevel = 'INFO'
)

$ErrorActionPreference = 'Stop'

# Resolve repo root and activate venv if present
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $scriptDir '..')).Path
Set-Location $root

$venvActivate = Join-Path $root "venv\Scripts\Activate.ps1"
if (Test-Path $venvActivate) { . $venvActivate }

function Get-RobotCmd {
    if (Get-Command robot -ErrorAction SilentlyContinue) { return @{Exe='robot'; BaseArgs=@()} }
    elseif (Get-Command python -ErrorAction SilentlyContinue) { return @{Exe='python'; BaseArgs=@('-m','robot')} }
    else { return $null }
}

function New-ResultPaths {
    param(
        [string]$Sub
    )
    $ts = Get-Date -Format yyyyMMdd_HHmmss
    $date = Get-Date -Format yyyyMMdd
    $resultsBase = if ($Env -eq 'uat') { 'results_uat' } else { 'results' }
    $outDir = Join-Path $root (Join-Path $resultsBase (Join-Path $ts $Sub))
    New-Item -ItemType Directory -Force -Path $outDir | Out-Null
    $consoleDir = Join-Path $root (Join-Path 'console_logs' (Join-Path $Env $Sub))
    New-Item -ItemType Directory -Force -Path $consoleDir | Out-Null
    $consoleLog = Join-Path $consoleDir ("console_" + $ts + ".txt")
    return @{ OutDir=$outDir; ConsoleLog=$consoleLog; Date=$date; Ts=$ts }
}

function Invoke-RobotSuite {
    param(
        [Parameter(Mandatory=$true)][string]$SuitePath,
        [Parameter(Mandatory=$true)][string]$Sub
    )
    if (-not (Test-Path $SuitePath)) { throw "Suite not found: $SuitePath" }
    $cmd = Get-RobotCmd
    if (-not $cmd) { throw "Neither 'robot' nor 'python' found in PATH." }
    $paths = New-ResultPaths -Sub $Sub

    $args = @()
    if ($cmd['BaseArgs']) { $args += $cmd['BaseArgs'] }
    $args += @('-v', "ENV_NAME:$Env", '--loglevel', $LogLevel, '-d', $paths.OutDir, $SuitePath)

    Write-Host ("[{0}] Running: {1} {2}" -f (Get-Date -Format o), $cmd['Exe'], ($args -join ' ')) -ForegroundColor Cyan
    $transcript = $false
    try {
        Start-Transcript -Path $paths.ConsoleLog -Append -Force | Out-Null
        $transcript = $true
    } catch {}
    & $cmd['Exe'] $args
    if ($transcript) {
        try { Stop-Transcript | Out-Null } catch {}
    }
    $code = $LASTEXITCODE
    Write-Host ("[{0}] Finished with exit code: {1}" -f (Get-Date -Format o), $code)
    Write-Host ("Robot log: " + (Join-Path $paths.OutDir 'log.html'))
    Write-Host ("Console log: " + $paths.ConsoleLog)

    try {
        $unifiedDir = Join-Path $root (Join-Path 'log_data/all' (Join-Path $paths.Date $Sub))
        New-Item -ItemType Directory -Force -Path $unifiedDir | Out-Null
        Copy-Item -Path $paths.ConsoleLog -Destination (Join-Path $unifiedDir (Split-Path $paths.ConsoleLog -Leaf)) -Force
    } catch {}

    return $code
}

function Run-Consider { Invoke-RobotSuite -SuitePath 'suites/consider/JobUpdateConsiderProcessAt1715.robot' -Sub 'consider' }
function Run-RDPP06 { Invoke-RobotSuite -SuitePath 'suites/rd-vatintra-pp06-service/rd-vatintra-pp06-service.robot' -Sub 'rd_vatintra_pp06_service' }
function Run-AfterProcess {
    # Enforce order: VAT then SBT (sequential)
    $code1 = Invoke-RobotSuite -SuitePath 'suites/after_process/JobUpdateDataAfterProcessOn0300_VAT.robot' -Sub 'after_process_vat'
    $code2 = Invoke-RobotSuite -SuitePath 'suites/after_process/JobUpdateDataAfterProcessOn0300_SBT.robot' -Sub 'after_process_sbt'
    if ($code1 -ne 0) { return $code1 }
    return $code2
}
function Run-Transfer1700 { Invoke-RobotSuite -SuitePath 'suites/transfer/jobTransferDataInternetOn1700.robot' -Sub 'transfer_1700' }
function Run-Transfer2359 { Invoke-RobotSuite -SuitePath 'suites/transfer/jobTransferDataInternetOn2359.robot' -Sub 'transfer_2359' }
function Run-TransferAll {
    $c1 = Run-Transfer1700
    $c2 = Run-Transfer2359
    if ($c1 -ne 0) { return $c1 }
    return $c2
}

# Dispatcher
$exit = 0
switch ($Target) {
    'consider'      { $exit = Run-Consider }
    'rd_pp06'       { $exit = Run-RDPP06 }
    'after_process' { $exit = Run-AfterProcess }
    'transfer1700'  { $exit = Run-Transfer1700 }
    'transfer2359'  { $exit = Run-Transfer2359 }
    'transfer_all'  { $exit = Run-TransferAll }
    'all'           {
        $parts = @('consider','rd_pp06','after_process','transfer1700','transfer2359')
        foreach ($p in $parts) {
            Write-Host ("--- Running part: {0}" -f $p) -ForegroundColor Yellow
            switch ($p) {
                'consider'      { $rc = Run-Consider }
                'rd_pp06'       { $rc = Run-RDPP06 }
                'after_process' { $rc = Run-AfterProcess }
                'transfer1700'  { $rc = Run-Transfer1700 }
                'transfer2359'  { $rc = Run-Transfer2359 }
            }
            if ($rc -ne 0) { $exit = $rc; break }
        }
    }
}

exit $exit
