param(
    [string]$Time = '03:00',
    [switch]$Highest
)

$ErrorActionPreference = 'Stop'

# Resolve repo root and script path
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $scriptDir '..')).Path
Set-Location $root

$prodBat = Join-Path $root 'scripts\PROD_after_process(0300).bat'

if (-not (Test-Path $prodBat)) { throw "Missing file: $prodBat" }

$task = @{ Name = 'Robot AfterProcess PROD 03-00'; Bat = $prodBat; Desc = 'Run PROD AfterProcess at 03:00 daily' }

$name = $task.Name
$bat  = $task.Bat
$desc = $task.Desc

try {
    $existing = Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue
    if ($existing) {
        Write-Host "Task exists. Removing: $name"
        Unregister-ScheduledTask -TaskName $name -Confirm:$false
    }
} catch {}

$action  = New-ScheduledTaskAction -Execute 'cmd.exe' -Argument ("/c `"$bat`"")
$trigger = New-ScheduledTaskTrigger -Daily -At $Time

if ($Highest) {
    $principal = New-ScheduledTaskPrincipal -UserId $env:UserName -RunLevel Highest
    Register-ScheduledTask -TaskName $name -Action $action -Trigger $trigger -Principal $principal -Description $desc | Out-Null
} else {
    Register-ScheduledTask -TaskName $name -Action $action -Trigger $trigger -Description $desc | Out-Null
}

Write-Host "Registered: $name at $Time" -ForegroundColor Green
Write-Host 'Tip: SCHTASKS /Run /TN "Robot AfterProcess PROD 03-00" to test run.' -ForegroundColor Yellow
exit 0

