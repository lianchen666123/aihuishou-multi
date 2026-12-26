#!/usr/bin/env python3
"""Packages the project source into ../aihuishou-multi.zip (no build output)."""

from __future__ import annotations

import sys
import zipfile
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT.parent / "aihuishou-multi.zip"
EXCLUDED_PARTS = {".git", "__pycache__", "build", "dist", "xcuserdata", "_vendor", "_tmp", "_wheels"}
EXCLUDED_NAMES = {".DS_Store"}


def main() -> int:
    files = []
    for path in sorted(ROOT.rglob("*")):
        if not path.is_file():
            continue
        relative = path.relative_to(ROOT)
        if any(part in EXCLUDED_PARTS for part in relative.parts) or path.name in EXCLUDED_NAMES:
            continue
        files.append((path, relative))

    with zipfile.ZipFile(OUTPUT, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
        for path, relative in files:
            arcname = f"{ROOT.name}/{relative.as_posix()}"
            info = zipfile.ZipInfo(arcname, date_time=(2026, 12, 26, 0, 0, 0))
            info.compress_type = zipfile.ZIP_DEFLATED
            permissions = 0o755 if relative.suffix == ".sh" else 0o644
            info.external_attr = (permissions & 0xFFFF) << 16
            archive.writestr(info, path.read_bytes())

    print(f"Wrote {OUTPUT} ({OUTPUT.stat().st_size} bytes, {len(files)} files)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
