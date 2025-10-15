#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$ROOT"

PY="python3"
if ! command -v "$PY" >/dev/null 2>&1; then
  if command -v python >/dev/null 2>&1; then
    PY="python"
  else
    echo "Python not found. Please install Python 3.10+" >&2
    exit 1
  fi
fi

VENV="$ROOT/.venv"
VENV_PY="$VENV/bin/python"

if [[ ! -x "$VENV_PY" ]]; then
  echo "Creating virtual environment at $VENV"
  "$PY" -m venv "$VENV"
else
  echo "Virtual environment already exists at $VENV"
fi

echo "Upgrading pip/setuptools/wheel"
"$VENV_PY" -m pip install -U pip setuptools wheel

if [[ -f requirements.txt ]]; then
  echo "Installing requirements from requirements.txt"
  "$VENV_PY" -m pip install -r requirements.txt
else
  echo "Warning: requirements.txt not found" >&2
fi

if [[ -f scripts/validate_json.py ]]; then
  echo "Running JSON validation"
  "$VENV_PY" scripts/validate_json.py
fi

if [[ -f scripts/cleanup_unused_json.py ]]; then
  echo "Scanning for unused JSONs (dry-run)"
  "$VENV_PY" scripts/cleanup_unused_json.py
fi

echo ""
echo "Setup complete. To activate the environment in this shell:"
echo "  source .venv/bin/activate"
echo ""
echo "Sample run commands:"
echo "  robot -v ENV_NAME:uat suites/transfer"
echo "  robot -v ENV_NAME:prod suites/after_process"

