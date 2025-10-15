param(
    [string]$Time = '05:30',
    [switch]$Highest
)

$ErrorActionPreference = 'Stop'

# Resolve repo root and script path
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $scriptDir '..')).Path
Set-Location $root

$prodBat = Join-Path $root 'scripts\PROD_getRequestFormK10(0530).bat'

if (-not (Test-Path $prodBat)) { throw "Missing file: $prodBat" }

$task = @{ Name = 'Robot getRequestFormK10 PROD 05-30'; Bat = $prodBat; Desc = 'Run PROD getRequestFormK10 at 05:30 daily' }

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
Write-Host 'Tip: SCHTASKS /Run /TN "Robot getRequestFormK10 PROD 05-30" to test run.' -ForegroundColor Yellow
exit 0

