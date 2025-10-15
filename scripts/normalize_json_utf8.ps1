param(
    [string]$Root = (Split-Path -Parent $MyInvocation.MyCommand.Path)
)

$ErrorActionPreference = 'Stop'
Set-Location (Resolve-Path (Join-Path $Root '..'))

$files = Get-ChildItem -Recurse -Path 'data' -Include *.json -ErrorAction SilentlyContinue
if (-not $files) { Write-Host 'No JSON files under data/'; exit 0 }

foreach ($f in $files) {
    try {
        $bytes = [System.IO.File]::ReadAllBytes($f.FullName)
        # Detect UTF-8 BOM (EF BB BF)
        if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
            $trimmed = $bytes[3..($bytes.Length-1)]
            [System.IO.File]::WriteAllBytes($f.FullName, $trimmed)
            Write-Host "Removed BOM: $($f.FullName)" -ForegroundColor Green
        }
    } catch {
        Write-Warning "Skip: $($f.FullName) ($_ )"
    }
}

Write-Host 'Normalization done.'
exit 0

