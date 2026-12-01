#!/usr/bin/env python3
"""Fast structural checks for the Unity source tree. This is not a Unity compile."""
from pathlib import Path
import json
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
SCRIPTS = ROOT / "Assets" / "Scripts"

REQUIRED = [
    "Bootstrap/SanVeroBootstrap.cs",
    "Player/FirstPersonController.cs",
    "Systems/SanVeroGameShell.cs",
    "Systems/PlayerVitalsSystem.cs",
    "Systems/SaveSlotSystem.cs",
    "Systems/StoryCampaignSystem.cs",
    "World/HealthStation.cs",
    "World/TrafficSystem.cs",
    "World/VehicleController.cs",
]

def strip_csharp_literals_and_comments(source):
    out = []
    i = 0
    state = "code"
    verbatim = False
    while i < len(source):
        ch = source[i]
        nxt = source[i + 1] if i + 1 < len(source) else ""
        if state == "code":
            if ch == "/" and nxt == "/":
                state = "line"
                out.extend("  ")
                i += 2
                continue
            if ch == "/" and nxt == "*":
                state = "block"
                out.extend("  ")
                i += 2
                continue
            if ch == '"':
                verbatim = i > 0 and source[i - 1] == "@"
                state = "string"
                out.append(" ")
                i += 1
                continue
            if ch == "'":
                state = "char"
                out.append(" ")
                i += 1
                continue
            out.append(ch)
            i += 1
            continue
        if state == "line":
            if ch == "\n":
                state = "code"
                out.append("\n")
            else:
                out.append(" ")
            i += 1
            continue
        if state == "block":
            if ch == "*" and nxt == "/":
                out.extend("  ")
                state = "code"
                i += 2
            else:
                out.append("\n" if ch == "\n" else " ")
                i += 1
            continue
        if state == "string":
            if verbatim and ch == '"' and nxt == '"':
                out.extend("  ")
                i += 2
                continue
            if ch == "\\" and not verbatim:
                out.extend("  ")
                i += 2
                continue
            if ch == '"':
                state = "code"
            out.append("\n" if ch == "\n" else " ")
            i += 1
            continue
        if state == "char":
            if ch == "\\":
                out.extend("  ")
                i += 2
                continue
            if ch == "'":
                state = "code"
            out.append(" ")
            i += 1
    return "".join(out)

def check_delimiters(path, source):
    clean = strip_csharp_literals_and_comments(source)
    pairs = {")": "(", "]": "[", "}": "{"}
    stack = []
    for line_no, line in enumerate(clean.splitlines(), 1):
        for ch in line:
            if ch in "([{":
                stack.append((ch, line_no))
            elif ch in ")]}":
                if not stack or stack[-1][0] != pairs[ch]:
                    raise RuntimeError(f"{path}:{line_no}: unexpected {ch}")
                stack.pop()
    if stack:
        ch, line_no = stack[-1]
        raise RuntimeError(f"{path}:{line_no}: unclosed {ch}")

def main():
    errors = []
    all_sources = []
    for relative in REQUIRED:
        path = SCRIPTS / relative
        if not path.is_file():
            errors.append(f"Missing required source: {path.relative_to(ROOT)}")
            continue
        source = path.read_text(encoding="utf-8")
        all_sources.append((path, source))
        try:
            check_delimiters(path.relative_to(ROOT), source)
        except RuntimeError as exc:
            errors.append(str(exc))

    version_file = ROOT / "ProjectSettings" / "ProjectVersion.txt"
    if not version_file.is_file() or "6000.0.0f1" not in version_file.read_text(encoding="utf-8"):
        errors.append("Unity editor version must be pinned to 6000.0.0f1")

    scene = ROOT / "Assets" / "Scenes" / "SanVero.unity"
    if not scene.is_file():
        errors.append("Missing boot scene Assets/Scenes/SanVero.unity")

    manifest = ROOT / "Packages" / "manifest.json"
    try:
        json.loads(manifest.read_text(encoding="utf-8"))
    except Exception as exc:
        errors.append(f"Invalid Unity package manifest: {exc}")

    combined = "\n".join(source for _, source in all_sources)
    invariants = {
        "runtime bootstrap": "RuntimeInitializeOnLoadMethod" in combined,
        "new game reset": "ResetNewGameState" in combined,
        "latest save selection": "GetLatestSlotIndex" in combined,
        "fall damage": "ApplyDamage" in combined and "peakFallSpeed" in combined,
        "first-aid kiosk": "HealthStation.Create" in combined and "TreatmentCost" in combined,
        "traffic integration": "AddComponent<TrafficSystem>" in combined,
        "touch controls": "Input.touches" in combined,
    }
    for label, ok in invariants.items():
        if not ok:
            errors.append(f"Missing required gameplay invariant: {label}")

    class_names = {}
    for path in SCRIPTS.rglob("*.cs"):
        source = path.read_text(encoding="utf-8")
        clean = strip_csharp_literals_and_comments(source)
        for match in re.finditer(r"\bclass\s+(\w+)", clean):
            name = match.group(1)
            class_names.setdefault(name, []).append(path.relative_to(ROOT).as_posix())
    duplicates = {name: locations for name, locations in class_names.items() if len(locations) > 1}
    for name, locations in duplicates.items():
        errors.append(f"Duplicate class {name}: {', '.join(locations)}")

    if errors:
        print("San Vero source checks FAILED:")
        for error in errors:
            print(" - " + error)
        return 1
    print(f"San Vero source checks passed: {len(all_sources)} core scripts, Unity 6 project files, gameplay invariants and unique class names.")
    print("Note: these checks do not replace Unity Editor compilation or Android device testing.")
    return 0

if __name__ == "__main__":
    sys.exit(main())
