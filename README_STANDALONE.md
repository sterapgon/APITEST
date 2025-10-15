# Standalone Robot Runner Setup

Follow these steps when moving the package to a fresh Windows machine.

1. Copy the entire project folder to the target machine (keep the internal folder structure intact).
2. Open a PowerShell or Command Prompt **as the user** who will run the tests and navigate into the copied folder.
3. Run `scripts\Run_Bootstrap.bat` once. This creates the local virtual environment (`.venv`), installs dependencies from `requirements.txt`, and drops a `robot.cmd` shim in the project root.
4. After bootstrap completes, pick one of the launchers under `scripts\`:
   - Environment-specific launchers such as `UAT_transfer_1700_PP01.bat`, `PROD_transfer_(1700).bat`, etc. Each file already targets a single suite with the correct `ENV_NAME` value.
   - The generic runner `Run_Robot_Standalone.bat <uat|prod> <suite_or_directory>` when you just need to point at any suite once the environment is prepared.
5. Outputs (`output.xml`, `log.html`, `report.html`) land in the project root by default; archive or clean them as needed before the next run.

## Available batch launchers

- `Run_Bootstrap.bat` - creates or updates the virtual environment and installs dependencies.
- `Run_Robot_Standalone.bat` - run any suite or directory after bootstrap with a chosen `ENV_NAME`.
- `UAT_*.bat` / `PROD_*.bat` - curated one-click launchers for frequently used suites.

> Tip: If Windows blocks the bootstrap script, right-click the `.zip` before extracting and choose **Unblock**, or run `Unblock-File .\bootstrap.ps1` once in PowerShell.
