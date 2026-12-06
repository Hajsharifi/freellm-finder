#!/usr/bin/env python3
"""Summarises the per-file coverage of an `lcov.info` file.

The summary lists the files with the most uncovered lines, so a gap in the
coverage can be closed where it matters instead of everywhere at once.

Usage: python3 tool/coverage_report.py [coverage/lcov.info] [--min-lines N]
"""

from __future__ import annotations

import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent


def parse(path: pathlib.Path) -> list[tuple[str, int, int]]:
    files: list[tuple[str, int, int]] = []
    current = ""
    found = 0
    covered = 0
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith("SF:"):
            current = line[3:].strip()
            found = 0
            covered = 0
        elif line.startswith("LF:"):
            found = int(line[3:].strip())
        elif line.startswith("LH:"):
            covered = int(line[3:].strip())
        elif line == "end_of_record":
            files.append((current, covered, found))
            current = ""
    return files


def main() -> int:
    target = ROOT / "coverage" / "lcov.info"
    min_lines = 20
    args = sys.argv[1:]
    positional: list[str] = []
    index = 0
    while index < len(args):
        arg = args[index]
        if arg == "--min-lines" and index + 1 < len(args):
            min_lines = int(args[index + 1])
            index += 2
            continue
        if not arg.startswith("--"):
            positional.append(arg)
        index += 1

    if positional:
        target = pathlib.Path(positional[0])

    if not target.exists():
        print(f"coverage_report: {target} does not exist")
        return 2

    rows = parse(target)
    rows.sort(key=lambda row: row[2] - row[1], reverse=True)

    total_found = sum(row[2] for row in rows)
    total_covered = sum(row[1] for row in rows)
    percent = total_covered * 100 / total_found if total_found else 0
    print(f"total: {total_covered}/{total_found} = {percent:.2f}%")

    print(f"{'file':<62}{'cov':>6}{'found':>7}{'miss':>7}")
    for name, covered, found in rows:
        if found < min_lines:
            continue
        relative = name.replace(str(ROOT) + "/", "")
        print(f"{relative:<62}{covered:>6}{found:>7}{found - covered:>7}")

    return 0


if __name__ == "__main__":
    sys.exit(main())
