param(
    [ValidateSet('prod','uat','both')]
    [string]$Env = 'both',
    [int]$Count = 3
)

$ErrorActionPreference = 'Stop'

# Resolve repo root (parent of scripts)
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $scriptDir '..')).Path
Set-Location $root

function Test-ResultsDir {
    param(
        [string]$Label,
        [string]$DirName,
        [int]$Count
    )

    $base = Join-Path $root $DirName
    if (-not (Test-Path $base)) {
        Write-Warning "[$Label] Results directory not found: $base"
        return $false
    }

    $dirs = Get-ChildItem -Path $base -Directory -ErrorAction SilentlyContinue |
            Sort-Object LastWriteTime -Descending | Select-Object -First $Count
    if (-not $dirs -or $dirs.Count -eq 0) {
        Write-Host "[$Label] No timestamped run folders yet in $base"
        return $false
    }

    $ok = $true
    foreach ($d in $dirs) {
        $runTxt = Join-Path $d.FullName 'run.txt'
        $hasTxt = Test-Path $runTxt
        $mark = if ($hasTxt) { '✓' } else { '✗' }
        Write-Host ("[{0}] {1}  run.txt: {2}  ({3})" -f $Label, $d.Name, $mark, $runTxt)
        if (-not $hasTxt) { $ok = $false }
    }
    return $ok
}

$overall = $true
switch ($Env) {
    'prod' { if (-not (Test-ResultsDir -Label 'PROD' -DirName 'results' -Count $Count)) { $overall = $false } }
    'uat'  { if (-not (Test-ResultsDir -Label 'UAT'  -DirName 'results_uat' -Count $Count)) { $overall = $false } }
    'both' {
        if (-not (Test-ResultsDir -Label 'PROD' -DirName 'results' -Count $Count)) { $overall = $false }
        if (-not (Test-ResultsDir -Label 'UAT'  -DirName 'results_uat' -Count $Count)) { $overall = $false }
    }
}

if ($overall) { exit 0 } else { exit 2 }

