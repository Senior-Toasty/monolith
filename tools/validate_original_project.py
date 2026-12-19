#!/usr/bin/env python3
"""Static validation for the recovered Monolith Godot project.

Checks that the canonical ZIP is intact, that original-godot/ is a faithful
extraction, that every resource referenced by project.godot, scenes and
scripts exists, and that the Phase 0 documentation is present.

Run from the repository root:
    python3 tools/validate_original_project.py

No third-party Python packages are required.
"""

from __future__ import annotations

import hashlib
import re
import sys
import zipfile
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ZIP_PATH = ROOT / "recovered-project.zip"
EXTRACTED = ROOT / "original-godot"

EXPECTED_ZIP_SHA256 = "3dd32ff55579aa0d9c38ed6842ef7a320e9be920926dd0c3206dea79bea785d5"
EXPECTED_ZIP_ENTRIES = 619

REQUIRED_DOCS = [
    "AGENTS.md",
    "rulestofollow.md",
    "HANDOFF.md",
    "PROGRESS.md",
    "ROADMAP.md",
    "ARCHITECTURE.md",
    "docs/ORIGINAL_GAME_AUDIT.md",
    "docs/TESTING.md",
    "docs/CI_CD.md",
]

RES_RE = re.compile(r"res://([^\"\n]+)")


class ValidationError(RuntimeError):
    pass


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def validate_zip() -> zipfile.ZipFile:
    if not ZIP_PATH.is_file():
        raise ValidationError(f"missing canonical archive: {ZIP_PATH}")

    actual_sha = sha256_file(ZIP_PATH)
    if actual_sha != EXPECTED_ZIP_SHA256:
        raise ValidationError(
            "recovered-project.zip hash changed\n"
            f"  expected: {EXPECTED_ZIP_SHA256}\n"
            f"  actual:   {actual_sha}\n"
            "The archive is the canonical original. Do not replace it without a documented decision."
        )

    archive = zipfile.ZipFile(ZIP_PATH)
    bad = archive.testzip()
    if bad is not None:
        raise ValidationError(f"corrupt ZIP entry: {bad}")

    entries = archive.namelist()
    if len(entries) != EXPECTED_ZIP_ENTRIES:
        raise ValidationError(
            f"unexpected ZIP entry count: {len(entries)} (expected {EXPECTED_ZIP_ENTRIES})"
        )

    return archive


def validate_extraction(archive: zipfile.ZipFile) -> int:
    if not EXTRACTED.is_dir():
        raise ValidationError(
            "original-godot/ is missing. Extract the canonical archive with:\n"
            "  python3 -c \"import zipfile; zipfile.ZipFile('recovered-project.zip').extractall('original-godot')\""
        )

    checked = 0
    for info in archive.infolist():
        if info.is_dir():
            continue
        target = EXTRACTED / info.filename
        if not target.is_file():
            raise ValidationError(f"missing extracted file: {info.filename}")
        if target.stat().st_size != info.file_size:
            raise ValidationError(f"size mismatch for extracted file: {info.filename}")
        extracted_sha = sha256_file(target)
        archived_sha = hashlib.sha256(archive.read(info)).hexdigest()
        if extracted_sha != archived_sha:
            raise ValidationError(f"content mismatch for extracted file: {info.filename}")
        checked += 1

    return checked


def validate_project_config() -> None:
    project_file = EXTRACTED / "project.godot"
    if not project_file.is_file():
        raise ValidationError("original-godot/project.godot is missing")

    text = project_file.read_text(encoding="utf-8", errors="replace")

    main_scene = re.search(r'run/main_scene="res://([^"]+)"', text)
    if not main_scene:
        raise ValidationError("project.godot has no run/main_scene")
    if not (EXTRACTED / main_scene.group(1)).is_file():
        raise ValidationError(f"main scene does not exist: {main_scene.group(1)}")

    for name, path in re.findall(r'^([A-Za-z_][A-Za-z0-9_]*)="\*?res://([^"]+)"', text, re.M):
        if not (EXTRACTED / path).is_file():
            raise ValidationError(f"autoload {name} points to missing file: {path}")

    for path in re.findall(r'"path": "res://([^"]+)"', text):
        if not (EXTRACTED / path).is_file():
            raise ValidationError(f"global script class points to missing file: {path}")


def validate_resource_references() -> tuple[int, int]:
    scene_files = sorted(EXTRACTED.rglob("*.tscn"))
    resource_files = sorted(EXTRACTED.rglob("*.tres"))
    script_files = sorted(EXTRACTED.rglob("*.gd"))

    references: set[str] = set()
    for path in [*scene_files, *resource_files, *script_files]:
        text = path.read_text(encoding="utf-8", errors="replace")
        for match in RES_RE.finditer(text):
            reference = match.group(1)
            if reference.endswith(".import"):
                continue
            references.add(reference)

    missing = sorted(ref for ref in references if not (EXTRACTED / ref).exists())
    if missing:
        raise ValidationError("missing resources:\n  " + "\n  ".join(missing))

    return len(scene_files), len(script_files)


def validate_docs() -> None:
    missing = [name for name in REQUIRED_DOCS if not (ROOT / name).is_file()]
    empty = [name for name in REQUIRED_DOCS if (ROOT / name).is_file() and (ROOT / name).stat().st_size == 0]
    if missing or empty:
        details = []
        if missing:
            details.append("missing: " + ", ".join(missing))
        if empty:
            details.append("empty: " + ", ".join(empty))
        raise ValidationError("documentation incomplete (" + "; ".join(details) + ")")


def inventory() -> dict[str, int]:
    counts: Counter[str] = Counter()
    for path in EXTRACTED.rglob("*"):
        if path.is_file():
            counts[path.suffix.lower() or "(none)"] += 1
    return dict(sorted(counts.items()))


def unused_assets() -> list[str]:
    """Report project assets that no scene, script or config references."""
    all_assets = [
        path
        for path in EXTRACTED.rglob("*")
        if path.is_file()
        and path.suffix.lower() in {".png", ".mp3", ".ttf", ".otf", ".wav", ".ogg"}
    ]
    referenced: set[Path] = set()
    for path in [*EXTRACTED.rglob("*.tscn"), *EXTRACTED.rglob("*.tres"), *EXTRACTED.rglob("*.gd"), EXTRACTED / "project.godot"]:
        text = path.read_text(encoding="utf-8", errors="replace")
        for match in RES_RE.finditer(text):
            referenced.add(EXTRACTED / match.group(1))

    return sorted(str(path.relative_to(EXTRACTED)) for path in all_assets if path not in referenced)


def main() -> int:
    try:
        archive = validate_zip()
        extracted_count = validate_extraction(archive)
        validate_project_config()
        scene_count, script_count = validate_resource_references()
        validate_docs()
    except ValidationError as error:
        print(f"VALIDATION FAILED: {error}", file=sys.stderr)
        return 1

    counts = inventory()
    print("Monolith original-project validation")
    print(f"  canonical ZIP: {ZIP_PATH.name}")
    print(f"  SHA-256:       {EXPECTED_ZIP_SHA256}")
    print(f"  ZIP entries:   {EXPECTED_ZIP_ENTRIES}")
    print(f"  extracted:     {extracted_count} files verified byte-for-byte")
    print(f"  scenes:        {scene_count}")
    print(f"  scripts:       {script_count}")
    print("  inventory:     " + ", ".join(f"{suffix or 'none'}={count}" for suffix, count in counts.items()))
    print("  docs:          all required Phase 0 documents present")

    unused = unused_assets()
    if unused:
        print("  unreferenced assets (kept, not shipped unless a later phase opts in):")
        for path in unused:
            print(f"    - {path}")

    print("VALIDATION OK")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
