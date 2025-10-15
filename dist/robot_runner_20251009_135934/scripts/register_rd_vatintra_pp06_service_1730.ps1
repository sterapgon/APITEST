param(
    [string]$Time = '17:30',
    [switch]$Highest
)

$ErrorActionPreference = 'Stop'

# Resolve repo root and script path
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $scriptDir '..')).Path
Set-Location $root

$prodBat = Join-Path $root 'scripts\PROD_rd-vatintra-pp06-service(1730).bat'

if (-not (Test-Path $prodBat)) { throw "Missing file: $prodBat" }

$task = @{ Name = 'Robot rd-vatintra-pp06-service PROD 17-30'; Bat = $prodBat; Desc = 'Run PROD rd-vatintra-pp06-service at 17:30 daily' }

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
Write-Host 'Tip: SCHTASKS /Run /TN "Robot rd-vatintra-pp06-service PROD 17-30" to test run.' -ForegroundColor Yellow
exit 0

