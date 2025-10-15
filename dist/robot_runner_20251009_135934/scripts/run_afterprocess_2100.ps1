param(
    [switch]$MinimalOutput
)

$ErrorActionPreference = 'Stop'

# Resolve repo root (parent of scripts folder)
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $scriptDir "..")).Path
Set-Location $root

# Try activating virtualenv if exists (optional)
$venvActivate = Join-Path $root "venv\Scripts\Activate.ps1"
if (Test-Path $venvActivate) {
    . $venvActivate
}

# Prepare results directory with timestamp (Robot outputs only)
$ts = Get-Date -Format yyyyMMdd_HHmmss
$outBase = Join-Path $root ("results\" + $ts)
New-Item -ItemType Directory -Path $outBase -Force | Out-Null
Write-Host ("[{0}] Start scheduled run (21:00 daily)" -f (Get-Date -Format o))

function Get-ResultStats {
    param([string]$ResultDir)

    $out = [ordered]@{
        Total     = $null
        Pass      = $null
        Fail      = $null
        OutputXml = (Join-Path $ResultDir 'output.xml')
        LogHtml   = (Join-Path $ResultDir 'log.html')
        ReportHtml= (Join-Path $ResultDir 'report.html')
    }
    if (Test-Path $out.OutputXml) {
        try {
            $xml = [xml](Get-Content -Path $out.OutputXml -ErrorAction Stop)
            $stat = $xml.robot.statistics.total.stat[0]
            if ($null -ne $stat) {
                $out.Pass = [int]$stat.pass
                $out.Fail = [int]$stat.fail
                $out.Total = [int]$out.Pass + [int]$out.Fail
            }
        } catch {}
    }
    return [pscustomobject]$out
}

function Get-RobotCommand {
    if (Get-Command robot -ErrorAction SilentlyContinue) {
        return @{ Exe = 'robot'; BaseArgs = @() }
    } elseif (Get-Command python -ErrorAction SilentlyContinue) {
        return @{ Exe = 'python'; BaseArgs = @('-m','robot') }
    } else {
        return $null
    }
}

function Invoke-Robot {
    param(
        [string[]]$RobotArgs,
        [string]$LogPath
    )

    $cmd = Get-RobotCommand
    if (-not $cmd) {
        "[$(Get-Date -Format o)] ERROR: Neither 'robot' nor 'python' found in PATH." | Tee-Object -FilePath $LogPath -Append
        return 1
    }

    $base = $cmd['BaseArgs']
    if ($null -ne $base -and $base.Count -gt 0) {
        $allArgs = $base + $RobotArgs
    } else {
        $allArgs = $RobotArgs
    }
    & $cmd['Exe'] $allArgs
    return $LASTEXITCODE
}

function Run-Step {
    param([string]$name, [string[]]$RobotArgs)

    Write-Host ("[{0}] Running {1} ..." -f (Get-Date -Format o), $name)
    $code = Invoke-Robot -RobotArgs $RobotArgs -LogPath $null
    Write-Host ("[{0}] {1} exit code: {2}" -f (Get-Date -Format o), $name, $code)
    return $code
}

$exit1 = Run-Step -name "after_process" -RobotArgs @("-v","ENV_NAME:prod","-d",(Join-Path $outBase "after_process"),"suites/after_process")
$exit2 = Run-Step -name "transfer" -RobotArgs @("-v","ENV_NAME:prod","-d",(Join-Path $outBase "transfer"),"suites/transfer/00.00_VATSBT_TRANFER_subsuite.robot")

$final = [Math]::Max($exit1, $exit2)
Write-Host ("[{0}] Finished. Final exit code: {1}" -f (Get-Date -Format o), $final)

# Summary block to console and log
$apDir = Join-Path $outBase 'after_process'
$trDir = Join-Path $outBase 'transfer'
$s1 = Get-ResultStats -ResultDir $apDir
$s2 = Get-ResultStats -ResultDir $trDir

if (-not $MinimalOutput) {
    Write-Host "===== SUMMARY (PROD) ====="
    Write-Host "after_process: total=$($s1.Total) pass=$($s1.Pass) fail=$($s1.Fail) log=$($s1.LogHtml)"
    Write-Host "transfer     : total=$($s2.Total) pass=$($s2.Pass) fail=$($s2.Fail) log=$($s2.LogHtml)"
    Write-Host "Overall exit code: $final"
}

# Minimal response output (extract from app logs under log_data)
function Get-LatestAppLog {
    param([string]$SubDir)
    $dir = Join-Path $root (Join-Path 'log_data' $SubDir)
    if (-not (Test-Path $dir)) { return $null }
    $f = Get-ChildItem -Path $dir -File -ErrorAction SilentlyContinue |
         Sort-Object LastWriteTime -Descending | Select-Object -First 1
    return $f
}

if ($MinimalOutput) {
    $f1 = Get-LatestAppLog -SubDir 'after_process'
    $f2 = Get-LatestAppLog -SubDir 'transfer'
    $latest = $null
    if ($f1 -and $f2) { if ($f1.LastWriteTime -ge $f2.LastWriteTime) { $latest = $f1 } else { $latest = $f2 } }
    elseif ($f1) { $latest = $f1 } elseif ($f2) { $latest = $f2 }
    if ($latest) {
        $status = $null; $code = $null
        try {
            $m1 = Select-String -Path $latest.FullName -Pattern '"responseStatus"\s*:\s*"([^"]+)"' -AllMatches -ErrorAction SilentlyContinue
            if ($m1 -and $m1.Matches.Count -gt 0) { $status = $m1.Matches[-1].Groups[1].Value }
        } catch {}
        try {
            $m2 = Select-String -Path $latest.FullName -Pattern '"responseCode"\s*:\s*"([^"]+)"' -AllMatches -ErrorAction SilentlyContinue
            if ($m2 -and $m2.Matches.Count -gt 0) { $code = $m2.Matches[-1].Groups[1].Value }
        } catch {}
        if ($null -ne $status) { Write-Output '"responseStatus": "{0}"' -f $status }
        if ($null -ne $code)   { Write-Output '"responseCode": "{0}"'   -f $code }
    }
}

exit $final
