#!/usr/bin/env bash
set -euo pipefail

SUITE_PATH=${1:-suites}
ENV_NAME=${ENV_NAME:-custom}   # uat|prod|custom
BASE_URL=${BASE_URL:-}

if [ ! -d "$SUITE_PATH" ]; then
  echo "Suite path not found: $SUITE_PATH" >&2
  exit 1
fi

ARGS=()
# Derive BASE_URL from ENV_NAME if not provided
if [ -z "$BASE_URL" ]; then
  case "$ENV_NAME" in
    uat)  BASE_URL="${UAT_BASE_URL:-}" ;;
    prod) BASE_URL="${PROD_BASE_URL:-}" ;;
    *)    : ;;
  esac
fi

if [ -n "$BASE_URL" ]; then
  ARGS+=( -v "BASE_URL:$BASE_URL" )
fi
ARGS+=( "$SUITE_PATH" )

echo "Running: robot ${ARGS[*]}"
robot "${ARGS[@]}"
