Robot Runner Package

Usage:
1) Open PowerShell here and run:
   powershell -ExecutionPolicy Bypass -File .\bootstrap.ps1
   (first time only; creates .venv and installs dependencies)
2) Run a launcher under .\scripts\, e.g.:
   .\scripts\PROD_transfer_(1700).bat

Notes:
- Launchers cd into the package root before invoking 'robot'.
- A shim 'robot.cmd' is created so PATH changes are not required.
- To reinstall deps: powershell -File .\bootstrap.ps1 -ForceRecreate
