Robot Runner Package

Usage:
1) Open PowerShell here and run:
   powershell -ExecutionPolicy Bypass -File .\bootstrap.ps1
   (first time only; creates .venv and installs dependencies)
   - For a full environment check (LINE OA / rclone), you can instead run:
     .\scripts\setup_new_machine.bat
     which wraps the same bootstrap logic and extra validations.
2) Run a launcher under .\scripts\, e.g.:
   .\scripts\PROD_transfer_(1700).bat

Notes:
- Launchers cd into the package root before invoking 'robot'.
- A shim 'robot.cmd' is created so PATH changes are not required.
- To reinstall deps: powershell -File .\bootstrap.ps1 -ForceRecreate
