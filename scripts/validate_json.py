#!/usr/bin/env python3
"""
Validate all JSON under data/ for the Robot suites.

Rules:
- Top-level must be a list (array)
- Each item must be an object with non-empty string keys: url, token
- url must start with "/" or "http://" or "https://"
Exits with non-zero if any file fails.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path


def validate_file(path: Path) -> list[str]:
    errors: list[str] = []
    try:
        text = path.read_text(encoding="utf-8")
    except Exception as e:
        return [f"read-error: {e}"]

    try:
        data = json.loads(text)
    except Exception as e:
        return [f"json-parse-error: {e}"]

    if not isinstance(data, list):
        errors.append("top-level-not-array")
        # best-effort: treat as single item to continue validation
        items = [data]
    else:
        items = data

    for idx, item in enumerate(items, start=1):
        if not isinstance(item, dict):
            errors.append(f"item-{idx}:not-an-object")
            continue
        url = item.get("url")
        token = item.get("token")
        if not isinstance(url, str) or not url.strip():
            errors.append(f"item-{idx}:missing-or-empty-url")
        else:
            u = url.strip()
            if not (u.startswith("/") or u.startswith("http://") or u.startswith("https://")):
                errors.append(f"item-{idx}:url-must-start-with-slash-or-http(s)")
        if not isinstance(token, str) or not token.strip():
            errors.append(f"item-{idx}:missing-or-empty-token")

    return errors


def main() -> int:
    base = Path("data")
    if not base.exists():
        print("No data/ directory found; nothing to validate.")
        return 0

    json_files = sorted(base.rglob("*.json"))
    any_errors = False
    for jf in json_files:
        errs = validate_file(jf)
        if errs:
            any_errors = True
            print(f"[FAIL] {jf}")
            for e in errs:
                print(f"  - {e}")
        else:
            print(f"[OK]   {jf}")

    if any_errors:
        print("JSON validation failed.")
        return 1
    print("All JSON files valid.")
    return 0


if __name__ == "__main__":
    sys.exit(main())

