import os
import re
import shutil
from pathlib import Path


LEGACY_ROOTS = [
    Path('log_data/transfer'),
    Path('log_data/after_process'),
]

UNIFIED_ROOT = Path('log_data/all')


FILENAME_DATE_RE = re.compile(r"^log_(\d{4}-\d{2}-\d{2})[_-].*")


def move_file_to_date_dir(file_path: Path):
    match = FILENAME_DATE_RE.match(file_path.name)
    if not match:
        return False
    date_str = match.group(1)
    compact = date_str.replace('-', '')
    target_dir = file_path.parent / compact
    target_dir.mkdir(parents=True, exist_ok=True)
    target = target_dir / file_path.name
    try:
        shutil.move(str(file_path), str(target))
        print(f"Moved: {file_path} -> {target}")
        return True
    except Exception as e:
        print(f"Skip (error moving) {file_path}: {e}")
        return False


def collect_direct_txt(root: Path):
    # Only consider files directly under root (not already in date subfolders)
    if not root.exists():
        return []
    return [p for p in root.iterdir() if p.is_file() and p.suffix.lower() == '.txt']


def normalize_date_dir(name: str) -> str:
    # Accept YYYY-MM-DD or YYYYMMDD and return YYYYMMDD
    if re.fullmatch(r"\d{8}", name):
        return name
    if re.fullmatch(r"\d{4}-\d{2}-\d{2}", name):
        return name.replace('-', '')
    return ''


def move_legacy_tree(root: Path, category: str) -> int:
    moved = 0
    if not root.exists():
        return moved
    # 1) Move direct files in root using filename date
    for file_path in collect_direct_txt(root):
        m = FILENAME_DATE_RE.match(file_path.name)
        if not m:
            continue
        ymd = m.group(1).replace('-', '')
        target_dir = UNIFIED_ROOT / ymd / category
        target_dir.mkdir(parents=True, exist_ok=True)
        try:
            shutil.move(str(file_path), str(target_dir / file_path.name))
            print(f"Moved: {file_path} -> {target_dir / file_path.name}")
            moved += 1
        except Exception as e:
            print(f"Skip (error moving) {file_path}: {e}")
    # 2) Move files under date subfolders
    for sub in root.iterdir():
        if not sub.is_dir():
            continue
        ymd = normalize_date_dir(sub.name)
        if not ymd:
            continue
        target_dir = UNIFIED_ROOT / ymd / category
        target_dir.mkdir(parents=True, exist_ok=True)
        for file_path in sub.iterdir():
            if not file_path.is_file() or file_path.suffix.lower() != '.txt':
                continue
            try:
                shutil.move(str(file_path), str(target_dir / file_path.name))
                print(f"Moved: {file_path} -> {target_dir / file_path.name}")
                moved += 1
            except Exception as e:
                print(f"Skip (error moving) {file_path}: {e}")
        # remove empty legacy date dir
        try:
            if not any(sub.iterdir()):
                sub.rmdir()
        except Exception:
            pass
    return moved


def main():
    total = 0
    total += move_legacy_tree(Path('log_data/transfer'), 'transfer')
    total += move_legacy_tree(Path('log_data/after_process'), 'after_process')
    # Also move console logs into unified location
    total += move_console_logs()
    print(f"Done. Moved {total} files into {UNIFIED_ROOT}.")


CONSOLE_RE = re.compile(r"^console_(\d{8})_\d{6}\.txt$")
SUB_TO_GROUP = {
    'after_process': 'after_process',
    'after_process_1700': 'after_process',
    'transfer_00': 'transfer',
    'transfer_17': 'transfer',
}


def move_console_logs() -> int:
    moved = 0
    root = Path('console_logs')
    if not root.exists():
        return 0
    for env_dir in root.iterdir():
        if not env_dir.is_dir():
            continue
        for sub_dir in env_dir.iterdir():
            if not sub_dir.is_dir():
                continue
            group = SUB_TO_GROUP.get(sub_dir.name)
            if not group:
                continue
            for fp in sub_dir.glob('console_*.txt'):
                m = CONSOLE_RE.match(fp.name)
                if not m:
                    continue
                ymd = m.group(1)
                target_dir = UNIFIED_ROOT / ymd / group
                target_dir.mkdir(parents=True, exist_ok=True)
                try:
                    shutil.copy2(str(fp), str(target_dir / fp.name))
                    moved += 1
                    # keep original console logs; comment next line to move instead of copy
                    # fp.unlink()
                    print(f"Copied console: {fp} -> {target_dir / fp.name}")
                except Exception as e:
                    print(f"Skip (console copy) {fp}: {e}")
    return moved


if __name__ == '__main__':
    main()
