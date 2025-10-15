#!/usr/bin/env python3
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

targets = [
    # after_process PROD files
    ROOT / 'data/after_process/VATAFTERPROCESS.json',
    ROOT / 'data/after_process/SBTAFTERPROCESS.json',
]

# transfer PROD files: any *_PRD.json under data/transfer
targets.extend((ROOT / 'data/transfer').glob('*_PRD.json'))

changed = 0
for path in targets:
    if not path.exists():
        continue
    try:
        data = json.loads(path.read_text(encoding='utf-8'))
    except Exception as e:
        print(f"Skip (invalid JSON): {path} -> {e}")
        continue

    def strip_token(obj):
        if isinstance(obj, dict) and 'token' in obj:
            obj.pop('token', None)
        return obj

    before = json.dumps(data, ensure_ascii=False, sort_keys=True)
    if isinstance(data, list):
        data = [strip_token(item) for item in data]
    elif isinstance(data, dict):
        strip_token(data)

    after = json.dumps(data, ensure_ascii=False, sort_keys=True)
    if before != after:
        path.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding='utf-8')
        changed += 1
        print(f"Updated: {path.relative_to(ROOT)} (removed token fields)")
    else:
        print(f"No token fields found: {path.relative_to(ROOT)}")

print(f"Done. Files updated: {changed}")

