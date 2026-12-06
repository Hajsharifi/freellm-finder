#!/usr/bin/env python3
"""Mutation check for the modules that must not break.

A mutation changes one line of the source in a way that should break a test.
When every mutation is caught, the tests really guard that behaviour.

The script runs on a clean checkout: it restores every file it touches, so a
failure never leaves the working tree in a broken state.

Usage: python3 tool/mutation_check.py
"""

from __future__ import annotations

import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent

# Each mutation is (relative path, original line, replacement line, test that
# must fail).
MUTATIONS: list[tuple[str, str, str, str]] = [
    (
        "lib/probe/probe_redaction.dart",
        "return looksLikeACredential ? '***' : token;",
        "return token;",
        "test/probe/probe_redaction_test.dart",
    ),
    (
        "lib/probe/probe_redaction.dart",
        "final threshold = minLength < 1 ? 1 : minLength;",
        "final threshold = 1;",
        "test/probe/probe_redaction_test.dart",
    ),
    (
        "lib/probe/probe_redaction.dart",
        "return redactOpaqueCredentials(cleaned, minLength: minLength);",
        "return cleaned;",
        "test/probe/probe_service_test.dart",
    ),
    (
        "lib/probe/probe_request.dart",
        "return notFoundMessage ?? StringsFa.probeModelNotFound;",
        "return StringsFa.probeModelNotFound;",
        "test/discovery/model_probe_test.dart",
    ),
    (
        "lib/probe/probe_request.dart",
        "case 403:",
        "case 402:",
        "test/discovery/model_probe_test.dart",
    ),
    (
        "lib/probe/history_sanitizer.dart",
        "return redactOpaqueCredentials(cleaned, minLength: _minLength);",
        "return cleaned;",
        "test/probe/history_sanitizer_test.dart",
    ),
    (
        "lib/probe/history_sanitizer.dart",
        "if (rowId == row.rowId &&",
        "if (true &&",
        "test/probe/history_sanitizer_test.dart",
    ),
    (
        "lib/probe/history_sanitizer.dart",
        "return '${ordered.length}:$hash:$_minLength';",
        "return '${ordered.length}:$hash';",
        "test/probe/history_sanitizer_test.dart",
    ),
]


def run(command: list[str]) -> int:
    return subprocess.call(command, cwd=ROOT)


def dirty_sources() -> list[str]:
    """The mutation targets that carry an uncommitted change.

    Only the files the script is about to rewrite matter: `flutter pub get`
    writes `pubspec.lock` and `.dart_tool/`, and a checkout that was never
    formatted must not stop the check.
    """
    dirty: list[str] = []
    for path in sorted({path for path, _, _, _ in MUTATIONS}):
        result = subprocess.call(
            ["git", "diff", "--quiet", "--", path], cwd=ROOT
        )
        if result != 0:
            dirty.append(path)
    return dirty


def main() -> int:
    dirty = dirty_sources()
    if dirty:
        print("mutation_check: the mutation targets are dirty; commit first.")
        for path in dirty:
            print(f"  - {path}")
        return 2

    caught = 0
    missed: list[str] = []

    for path, original, replacement, test in MUTATIONS:
        source = ROOT / path
        text = source.read_text(encoding="utf-8")
        if original not in text:
            print(f"mutation_check: SKIP {path}: the line moved")
            missed.append(f"{path}: the line moved")
            continue

        source.write_text(text.replace(original, replacement, 1), encoding="utf-8")
        try:
            result = run(["flutter", "test", test])
        finally:
            source.write_text(text, encoding="utf-8")

        if result == 0:
            print(f"mutation_check: MISSED {path}: {original}")
            missed.append(f"{path}: {original}")
        else:
            caught += 1
            print(f"mutation_check: caught {path}: {original}")

    print(f"mutation_check: {caught}/{len(MUTATIONS)} mutations caught")
    if missed:
        print("mutation_check: the following mutations survived:")
        for entry in missed:
            print(f"  - {entry}")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
