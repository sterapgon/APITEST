#!/usr/bin/env python3
"""
Scan for JSON files under data/ and move unreferenced ones to data/backup/.

Defaults to dry-run (show what would move). Use --apply to actually move.

Reference scan targets: suites/, scripts/, .github/, README_PROJECT_STRUCTURE.md
Excludes: data/backup/**, logs/, result artifacts, and other transient folders.
"""

from __future__ import annotations

import argparse
import os
from pathlib import Path
from typing import Iterable, List, Set

REPO_ROOT = Path(__file__).resolve().parents[1]
DATA_DIR = REPO_ROOT / "data"
BACKUP_DIR = DATA_DIR / "backup"

REFERENCE_ROOTS = [
    REPO_ROOT / "suites",
    REPO_ROOT / "scripts",
    REPO_ROOT / ".github",
    REPO_ROOT / "README_PROJECT_STRUCTURE.md",
]

REFERENCE_EXTS = {
    ".robot",
    ".py",
    ".ps1",
    ".sh",
    ".md",
    ".yml",
    ".yaml",
}

EXCLUDE_DIRS = {
    str(BACKUP_DIR.resolve()),
    str((REPO_ROOT / "log_data").resolve()),
    str((REPO_ROOT / "result").resolve()),
    str((REPO_ROOT / "pabot_results").resolve()),
    str((REPO_ROOT / ".git").resolve()),
}


def iter_json_files(root: Path) -> Iterable[Path]:
    for p in root.rglob("*.json"):
        # skip backup area explicitly
        if BACKUP_DIR in p.parents:
            continue
        yield p


def iter_reference_files() -> Iterable[Path]:
    for root in REFERENCE_ROOTS:
        if root.is_file():
            yield root
            continue
        if not root.exists():
            continue
        for p in root.rglob("*"):
            if p.is_dir():
                # prune excluded dirs
                try:
                    if str(p.resolve()) in EXCLUDE_DIRS:
                        # skip walking inside
                        continue
                except Exception:
                    pass
                continue
            if p.suffix.lower() in REFERENCE_EXTS:
                try:
                    if any(str(p.resolve()).startswith(ex) for ex in EXCLUDE_DIRS):
                        continue
                except Exception:
                    pass
                yield p


def build_reference_text_cache(files: Iterable[Path]) -> List[tuple[Path, str]]:
    cache: List[tuple[Path, str]] = []
    for f in files:
        try:
            text = f.read_text(encoding="utf-8", errors="ignore")
        except Exception:
            continue
        cache.append((f, text))
    return cache


def is_referenced(basename: str, references: List[tuple[Path, str]]) -> bool:
    # naive but effective: substring search in relevant files
    for _, text in references:
        if basename in text:
            return True
    return False


def decide_backup_destination(p: Path) -> Path:
    # keep category subfolder based on current location
    try:
        rel = p.relative_to(DATA_DIR)
    except ValueError:
        rel = Path(p.name)
    parts = list(rel.parts)
    category = parts[0] if parts else "misc"
    dest_dir = BACKUP_DIR / category
    return dest_dir / p.name


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--apply", action="store_true", help="Actually move unreferenced JSONs to data/backup/")
    parser.add_argument("--verbose", "-v", action="store_true", help="Verbose output")
    args = parser.parse_args()

    if not DATA_DIR.exists():
        print(f"Data directory not found: {DATA_DIR}")
        return 1

    json_files = list(iter_json_files(DATA_DIR))
    ref_cache = build_reference_text_cache(iter_reference_files())

    unused: List[Path] = []
    for jf in json_files:
        name = jf.name
        used = is_referenced(name, ref_cache)
        if args.verbose:
            print(f"CHECK {name:40s} -> {'USED' if used else 'UNUSED'}")
        if not used:
            unused.append(jf)

    if not unused:
        print("No unreferenced JSON files found. Nothing to do.")
        return 0

    print("Unreferenced JSON files:")
    for p in unused:
        dest = decide_backup_destination(p)
        print(f" - {p.relative_to(REPO_ROOT)} -> {dest.relative_to(REPO_ROOT)}")

    if not args.apply:
        print("\nDry-run mode. Re-run with --apply to move files.")
        return 0

    # Ensure destination directories and move files
    moved = 0
    for p in unused:
        dest = decide_backup_destination(p)
        dest.parent.mkdir(parents=True, exist_ok=True)
        p.rename(dest)
        moved += 1
        if args.verbose:
            print(f"Moved {p} -> {dest}")

    print(f"Moved {moved} file(s) to backup at {BACKUP_DIR}.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

