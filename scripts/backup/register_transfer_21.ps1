param(
    [string]$Time = '21:00',
    [switch]$Highest
)

$ErrorActionPreference = 'Stop'

# Resolve repo root and script paths
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $scriptDir '..')).Path
Set-Location $root

$prodBat = Join-Path $root 'scripts\PROD_Transfer_00_Run.bat'
$uatBat  = Join-Path $root 'scripts\UAT_Transfer_00_Run.bat'

if (-not (Test-Path $prodBat)) { throw "Missing file: $prodBat" }
if (-not (Test-Path $uatBat))  { throw "Missing file: $uatBat" }

$tasks = @(
    @{ Name = 'Robot Transfer00 PROD 21-00'; Bat = $prodBat; Desc = 'Run PROD transfer 00:00 at 21:00 daily' },
    @{ Name = 'Robot Transfer00 UAT 21-00';  Bat = $uatBat;  Desc = 'Run UAT transfer 00:00 at 21:00 daily' }
)

foreach ($t in $tasks) {
    $name = $t.Name
    $bat  = $t.Bat
    $desc = $t.Desc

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
}

Write-Host 'Done. Use SCHTASKS /Run /TN "<task name>" to test run.' -ForegroundColor Yellow
exit 0

