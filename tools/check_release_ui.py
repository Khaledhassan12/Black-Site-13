#!/usr/bin/env python3
"""A release build carries no developer UI.

1.0.3 shipped the diagnostics overlay and its four development buttons
("Replay check", "Autopilot", "Lighting test", "Copy log") to a phone: a
three-finger touch toggled it, and the buttons came with it. A runtime flag is
not enough - the user asked for the code path to be absent from the release
package - so the overlay lives in `ui/diagnostics/`, every shipping export
preset excludes that directory, and `core/diagnostics.gd` reaches it with
`load()` rather than `preload()` so the export never has to resolve it.

This check fails if any of that stops being true:

  A. a shipping preset (anything not named "... Test") does not exclude the
     developer directories;
  B. a script that ships `preload`s a developer path, which would pull the file
     back into the package even though the preset excludes it;
  C. a built artifact in build/ contains a developer path.

Run it from the repo root: python3 tools/check_release_ui.py
Exit code 0 means clean, 1 means a release would ship developer UI.
"""

import configparser
import os
import re
import sys
import zipfile

# Directories that must never reach a release package.
DEV_DIRS = [
    "ui/diagnostics/",
    "tests/",
    "addons/gut/",
    "addons/blacksite13_tools/",
    "tools/",
    "maps/lighting_test/",
]
# Presets that are not releases: the Android test build keeps the tools on
# purpose, so a developer can still use the overlay on a device.
DEV_PRESET_MARKERS = ("test", "dev")
# Where the packaged file table is scanned for developer paths.
ARTIFACT_DIRS = ["build/android", "build/android-test", "build/linux", "build/windows", "build/web"]

failures = []
notes = []


def fail(message):
    failures.append(message)


def read_presets():
    """[(name, exclude_filter)] for every preset in export_presets.cfg."""
    out = []
    section = None
    with open("export_presets.cfg", encoding="utf-8") as handle:
        for line in handle:
            line = line.strip()
            match = re.match(r'^\[preset\.\d+\]$', line)
            if match:
                section = {}
                out.append(section)
                continue
            if section is None or "=" not in line:
                continue
            key, _, value = line.partition("=")
            section[key.strip()] = value.strip().strip('"')
    return [(s.get("name", "?"), s.get("exclude_filter", "")) for s in out]


def is_dev_preset(name):
    low = name.lower()
    return any(marker in low for marker in DEV_PRESET_MARKERS)


def norm(pattern):
    """A preset writes `tests/*`; the check names `tests/`. Compare the stems."""
    return pattern.strip().rstrip("*").rstrip("/")


def check_presets():
    presets = read_presets()
    if not presets:
        fail("export_presets.cfg has no presets: cannot check what a release carries")
        return
    checked = 0
    for name, exclude in presets:
        if is_dev_preset(name):
            notes.append("preset %r keeps developer tools (not a release)" % name)
            continue
        checked += 1
        patterns = {norm(p) for p in exclude.split(",") if p.strip()}
        for dev in DEV_DIRS:
            if norm(dev) not in patterns:
                fail("preset %r does not exclude %s, so a release would carry it" % (name, dev))
    if checked == 0:
        fail("no shipping preset found in export_presets.cfg")


def shipping_scripts():
    """Every .gd file that a release package can contain."""
    for root, dirs, files in os.walk("."):
        rel = os.path.relpath(root, ".").replace(os.sep, "/")
        if rel == ".":
            rel = ""
        if any((rel + "/").lstrip("/").startswith(d) for d in DEV_DIRS):
            dirs[:] = []
            continue
        dirs[:] = [d for d in dirs if d not in (".git", ".godot", "build", "addons")]
        for name in files:
            if name.endswith(".gd") or name.endswith(".tscn"):
                yield (rel + "/" + name).lstrip("/")


def check_preloads():
    pattern = re.compile(r'preload\(\s*"res://([^"]+)"')
    for path in shipping_scripts():
        with open(path, encoding="utf-8", errors="replace") as handle:
            text = handle.read()
        for target in pattern.findall(text):
            for dev in DEV_DIRS:
                if target.startswith(dev):
                    fail("%s preloads %s: a preload pulls a developer file into the release "
                         "package even when the preset excludes it (use load() behind a gate)"
                         % (path, target))


def check_artifacts():
    found = 0
    for directory in ARTIFACT_DIRS:
        if not os.path.isdir(directory):
            continue
        for root, _dirs, files in os.walk(directory):
            for name in files:
                path = os.path.join(root, name)
                if name.endswith((".apk", ".aab")):
                    found += scan_zip(path)
                elif name.endswith((".pck", ".x86_64", ".exe", ".zip", ".wasm")):
                    found += scan_bytes(path)
    if found == 0:
        notes.append("no built artifact in build/ to scan (checked presets and sources only)")


def developer_path_hit(blob):
    for dev in DEV_DIRS:
        if dev.encode() in blob:
            return dev
    return None


def scan_zip(path):
    hits = 0
    with zipfile.ZipFile(path) as archive:
        for entry in archive.namelist():
            if any(dev in entry for dev in DEV_DIRS):
                fail("%s contains %s" % (path, entry))
                hits += 1
            if entry.endswith(".pck"):
                if developer_path_hit(archive.read(entry)):
                    fail("%s packs %s" % (path, entry))
                    hits += 1
    return hits


def scan_bytes(path):
    with open(path, "rb") as handle:
        blob = handle.read()
    dev = developer_path_hit(blob)
    if dev:
        fail("%s contains %s" % (path, dev))
        return 1
    return 0


def main():
    check_presets()
    check_preloads()
    check_artifacts()
    for note in notes:
        print("note: %s" % note)
    if failures:
        for message in failures:
            print("FAIL: %s" % message)
        print("\n%d problem(s): a release build would carry developer UI." % len(failures))
        return 1
    print("ok: no developer UI in a release build (presets, preloads and artifacts checked)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
