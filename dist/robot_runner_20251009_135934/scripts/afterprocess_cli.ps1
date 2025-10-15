param(
    [ValidateSet('uat','prod')]
    [string]$Env = 'uat',
    [ValidateSet('run','run-min','task-run','enable','disable','status','tail','open','show-config')]
    [string]$Action = 'run',
    [int]$Tail = 50,
    [switch]$Minimal
)

$ErrorActionPreference = 'Stop'

# Determine repo root
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $scriptDir '..')).Path
Set-Location $root

# Map by env
if ($Env -eq 'uat') {
    $taskName = 'Robot AfterProcess UAT 21-00'
    $resultsDirName = 'results_uat'
    $runScript = Join-Path $root 'scripts\run_afterprocess_uat.ps1'
} else {
    $taskName = 'Robot AfterProcess Daily 21-00'
    $resultsDirName = 'results'
    $runScript = Join-Path $root 'scripts\run_afterprocess_2100.ps1'
}

function Get-LatestRunPath {
    $base = Join-Path $root $resultsDirName
    if (-not (Test-Path $base)) { return $null }
    $latest = Get-ChildItem -Path $base -Directory -ErrorAction SilentlyContinue |
              Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($null -ne $latest) { return $latest.FullName } else { return $null }
}

function Get-LatestAppLogPath {
    $ap = Join-Path $root 'log_data\after_process'
    $tr = Join-Path $root 'log_data\transfer'
    $c = @()
    if (Test-Path $ap) { $f = Get-ChildItem -Path $ap -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1; if ($f) { $c += $f } }
    if (Test-Path $tr) { $f = Get-ChildItem -Path $tr -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1; if ($f) { $c += $f } }
    if ($c.Count -gt 0) { return ($c | Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName }
    return $null
}

switch ($Action) {
    'run' {
        $args = @('-NoProfile','-ExecutionPolicy','Bypass','-File',"$runScript")
        & powershell @args
        exit $LASTEXITCODE
    }
    'run-min' {
        $args = @('-NoProfile','-ExecutionPolicy','Bypass','-File',"$runScript","-MinimalOutput")
        & powershell @args
        exit $LASTEXITCODE
    }
    'task-run' {
        $starter = Join-Path $root 'scripts\start_scheduled_task_with_status.ps1'
        $args = @('-NoProfile','-ExecutionPolicy','Bypass','-File',"$starter",'-TaskName',"$taskName",'-ResultsDirName',"$resultsDirName")
        if ($Minimal) { $args += '-Minimal' }
        & powershell @args
        exit $LASTEXITCODE
    }
    'enable' {
        try { Enable-ScheduledTask -TaskName $taskName | Out-Null; Write-Host "Enabled: $taskName"; exit 0 } catch { Write-Error $_; exit 1 }
    }
    'disable' {
        try { Disable-ScheduledTask -TaskName $taskName | Out-Null; Write-Host "Disabled: $taskName"; exit 0 } catch { Write-Error $_; exit 1 }
    }
    'status' {
        try {
            $t = Get-ScheduledTask -TaskName $taskName
            $i = Get-ScheduledTaskInfo -TaskName $taskName
            Write-Host ("Task       : {0}" -f $t.TaskName)
            Write-Host ("State      : {0}" -f $t.State)
            Write-Host ("LastRun    : {0}" -f $i.LastRunTime)
            Write-Host ("LastResult : {0}" -f $i.LastTaskResult)
            Write-Host ("NextRun    : {0}" -f $i.NextRunTime)
            exit 0
        } catch { Write-Error $_; exit 1 }
    }
    'tail' {
        $latest = Get-LatestRunPath
        $target = $null
        if ($latest) {
            $runTxt = Join-Path $latest 'run.txt'
            $runLog = Join-Path $latest 'run.log'
            if (Test-Path $runTxt) { $target = $runTxt } elseif (Test-Path $runLog) { $target = $runLog }
        }
        if (-not $target) { $target = Get-LatestAppLogPath }
        if (-not $target) { Write-Error "No text log found (results or app logs)"; exit 1 }
        Write-Host ("Showing last {0} lines from: {1}" -f $Tail, $target)
        Get-Content -Path $target -Tail $Tail
        exit 0
    }
    'open' {
        $latest = Get-LatestRunPath
        $opened = $false
        if ($latest) {
            $apHtml = Join-Path $latest 'after_process\log.html'
            $trHtml = Join-Path $latest 'transfer\log.html'
            if (Test-Path $apHtml) { Write-Host ("Opening: {0}" -f $apHtml); Start-Process $apHtml | Out-Null; $opened = $true }
            elseif (Test-Path $trHtml) { Write-Host ("Opening: {0}" -f $trHtml); Start-Process $trHtml | Out-Null; $opened = $true }
        }
        if (-not $opened) {
            $appLog = Get-LatestAppLogPath
            if ($appLog) { Write-Host ("Opening: {0}" -f $appLog); Start-Process notepad.exe $appLog | Out-Null; $opened = $true }
        }
        if (-not $opened) { Write-Error "No log.html or app log found to open"; exit 1 }
        exit 0
    }
    'show-config' {
        try {
            $t = Get-ScheduledTask -TaskName $taskName
            Write-Host ("Task       : {0}" -f $t.TaskName)
            Write-Host '--- Triggers ---'
            $t.Triggers
            Write-Host '--- Actions ---'
            $t.Actions
            exit 0
        } catch { Write-Error $_; exit 1 }
    }
}
