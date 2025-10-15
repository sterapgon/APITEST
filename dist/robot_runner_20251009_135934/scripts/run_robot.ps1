param(
  [string]$SuitePath = "suites",
  [ValidateSet('uat','prod','custom')]
  [string]$EnvName = 'custom',
  [string]$BaseUrl = $env:BASE_URL
)

if (-not (Test-Path $SuitePath)) {
  Write-Error "Suite path not found: $SuitePath"; exit 1
}

$argsList = @()

# Derive BaseUrl from EnvName if not explicitly provided
if (-not $BaseUrl -or $BaseUrl.Trim() -eq '') {
  switch ($EnvName) {
    'uat'  { $BaseUrl = $env:UAT_BASE_URL }
    'prod' { $BaseUrl = $env:PROD_BASE_URL }
    Default { }
  }
}

if ($BaseUrl) { $argsList += @('-v', "BASE_URL:$BaseUrl") }
$argsList += $SuitePath

Write-Host "Running: robot $($argsList -join ' ')" -ForegroundColor Cyan
robot @argsList
