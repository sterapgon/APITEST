param(
    [Parameter(Mandatory=$true)]
    [string]$TaskName,
    [string]$ResultsDirName = 'results_uat',
    [int]$PollSeconds = 2,
    [switch]$NoSummary,
    [switch]$Minimal
)

$ErrorActionPreference = 'Stop'

# Locate repo root (parent of scripts)
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $scriptDir '..')).Path
Set-Location $root

$start = Get-Date
Write-Host "[$($start.ToString('o'))] Starting scheduled task: $TaskName"

try {
    Start-ScheduledTask -TaskName $TaskName
} catch {
    Write-Error "Failed to start scheduled task '$TaskName': $_"
    exit 1
}

function Get-TaskState {
    try { (Get-ScheduledTask -TaskName $TaskName).State } catch { 'Unknown' }
}

do {
    $state = Get-TaskState
    if (-not $Minimal) { Write-Host "[$(Get-Date -Format o)] State: $state" }
    if ($state -ne 'Running') { break }
    Start-Sleep -Seconds $PollSeconds
} while ($true)

$info = $null
try { $info = Get-ScheduledTaskInfo -TaskName $TaskName } catch {}
if ($info -and -not $Minimal) {
    Write-Host "LastRunTime   : $($info.LastRunTime)"
    Write-Host "LastTaskResult: $($info.LastTaskResult)"  # 0=Success
    Write-Host "NextRunTime   : $($info.NextRunTime)"
}

# Try to locate the latest results folder to show logs
$resultsPath = Join-Path $root $ResultsDirName
if (Test-Path $resultsPath) {
    $latest = Get-ChildItem -Path $resultsPath -Directory -ErrorAction SilentlyContinue |
              Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($latest) {
        $runTxt = Join-Path $latest.FullName 'run.txt'
        $runLog = Join-Path $latest.FullName 'run.log'
        if (-not $Minimal) { Write-Host "Latest results: $($latest.FullName)" }
        if (Test-Path $runTxt) { $target = $runTxt } else { $target = $runLog }
        if ($Minimal -and (Test-Path $target)) {
            $status = $null; $code = $null
            try {
                $m1 = Select-String -Path $target -Pattern '"responseStatus"\s*:\s*"([^"]+)"' -AllMatches -ErrorAction SilentlyContinue
                if ($m1 -and $m1.Matches.Count -gt 0) { $status = $m1.Matches[-1].Groups[1].Value }
            } catch {}
            try {
                $m2 = Select-String -Path $target -Pattern '"responseCode"\s*:\s*"([^"]+)"' -AllMatches -ErrorAction SilentlyContinue
                if ($m2 -and $m2.Matches.Count -gt 0) { $code = $m2.Matches[-1].Groups[1].Value }
            } catch {}
            if ($null -ne $status) { Write-Output '"responseStatus": "{0}"' -f $status }
            if ($null -ne $code)   { Write-Output '"responseCode": "{0}"'   -f $code }
        } elseif (-not $Minimal) {
            if (Test-Path $runTxt) {
                Write-Host "Console log   : $runTxt"
                if (-not $NoSummary) {
                    Write-Host "----- Tail of run.txt (last 40 lines) -----"
                    try { Get-Content -Path $runTxt -Tail 40 } catch {}
                }
            } elseif (Test-Path $runLog) {
                Write-Host "Console log   : $runLog"
                if (-not $NoSummary) {
                    Write-Host "----- Tail of run.log (last 40 lines) -----"
                    try { Get-Content -Path $runLog -Tail 40 } catch {}
                }
            } else {
                # Fallback to application logs under log_data
                $ap = Join-Path $root 'log_data\after_process'
                if (Test-Path $ap) {
                    $appLatest = Get-ChildItem -Path $ap -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
                    if ($appLatest) {
                        Write-Host "App log      : $($appLatest.FullName)"
                        if (-not $NoSummary) {
                            Write-Host "----- Tail of app log (last 40 lines) -----"
                            try { Get-Content -Path $appLatest.FullName -Tail 40 } catch {}
                        }
                    }
                }
            }
        }
    }
}

# Minimal mode fallback if no run.txt/log available
if ($Minimal -and -not (Test-Path (Join-Path $resultsPath '*'))) {
    $ap = Join-Path $root 'log_data\after_process'
    $tr = Join-Path $root 'log_data\transfer'
    $candidates = @()
    if (Test-Path $ap) { $f = Get-ChildItem -Path $ap -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1; if ($f) { $candidates += $f } }
    if (Test-Path $tr) { $f = Get-ChildItem -Path $tr -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1; if ($f) { $candidates += $f } }
    if ($candidates.Count -gt 0) {
        $latestApp = $candidates | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        $status = $null; $code = $null
        try {
            $m1 = Select-String -Path $latestApp.FullName -Pattern '"responseStatus"\s*:\s*"([^"]+)"' -AllMatches -ErrorAction SilentlyContinue
            if ($m1 -and $m1.Matches.Count -gt 0) { $status = $m1.Matches[-1].Groups[1].Value }
        } catch {}
        try {
            $m2 = Select-String -Path $latestApp.FullName -Pattern '"responseCode"\s*:\s*"([^"]+)"' -AllMatches -ErrorAction SilentlyContinue
            if ($m2 -and $m2.Matches.Count -gt 0) { $code = $m2.Matches[-1].Groups[1].Value }
        } catch {}
        if ($null -ne $status) { Write-Output '"responseStatus": "{0}"' -f $status }
        if ($null -ne $code)   { Write-Output '"responseCode": "{0}"'   -f $code }
    }
}

exit 0
