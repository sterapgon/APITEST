param(
    [string]$Root = (Split-Path -Parent $MyInvocation.MyCommand.Path)
)

$ErrorActionPreference = 'Stop'

Set-Location (Resolve-Path (Join-Path $Root '..'))

$files = Get-ChildItem -Recurse -Path 'data' -Include *.json -ErrorAction SilentlyContinue
if (-not $files) {
    Write-Host "No JSON files found under data/"
    exit 0
}

$changed = @()
foreach ($f in $files) {
    try {
        $raw = Get-Content -Path $f.FullName -Raw -ErrorAction Stop
        $json = $raw | ConvertFrom-Json -ErrorAction Stop
    } catch {
        Write-Warning "Skip (invalid JSON): $($f.FullName)"
        continue
    }

    $modified = $false

    if ($json -is [System.Collections.IEnumerable]) {
        foreach ($item in $json) {
            if ($item.PSObject.Properties.Match('token').Count -gt 0) {
                $item.PSObject.Properties.Remove('token')
                $modified = $true
            }
        }
    } else {
        if ($json.PSObject.Properties.Match('token').Count -gt 0) {
            $json.PSObject.Properties.Remove('token')
            $modified = $true
        }
    }

    if ($modified) {
        try {
            $json | ConvertTo-Json -Depth 100 | Out-File -FilePath $f.FullName -Encoding UTF8
            $changed += $f.FullName
        } catch {
            Write-Warning "Failed to write: $($f.FullName)"
        }
    }
}

if ($changed.Count -gt 0) {
    Write-Host "Removed 'token' from files:" -ForegroundColor Green
    $changed | ForEach-Object { Write-Host " - $_" }
    exit 0
} else {
    Write-Host "No 'token' fields found to remove."
    exit 0
}

