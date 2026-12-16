#!/usr/bin/env python3
"""Fails when a colour is written into the UI instead of read from the theme.

Every colour in the game comes from a Palette (ui/theme/palette.gd) through
UiStyle, so a theme change re-themes everything. A literal `Color(...)` in a
UI file is a colour that would survive a theme change, which is exactly the
bug the colour engine exists to prevent. See docs/decisions/0007.

Allowed, because none of them is a colour choice:
  Color.TRANSPARENT, Color.WHITE, Color.BLACK   (mask, no-tint, mix targets)
  Color(0.0, 0.0, 0.0, 0.0)                     (the "not set" sentinel)
  a line carrying `no-tint:`                    (white modulate, alpha only)
"""

import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SCANNED = [ROOT / "ui", ROOT / "game", ROOT / "modes", ROOT / "core"]
# The theme's own files hold the colours, and GameMode.TEAM_PALETTE is the
# teams' identity data (it goes over the wire); the theme draws it through
# Palette.team_colors.
EXEMPT = {"ui/theme/palette.gd", "ui/theme/theme_catalogue.gd", "ui/theme/tonal.gd",
          "modes/game_mode.gd"}
# Black and white with an alpha are ink and sheen, not a colour choice: an
# outline over the world, a shadow, a disabled edge, a dimmed glyph.
INK = r"Color\(\s*0(?:\.0*)?\s*,\s*0(?:\.0*)?\s*,\s*0(?:\.0*)?\s*,"
SHEEN = r"Color\(\s*1(?:\.0*)?\s*,\s*1(?:\.0*)?\s*,\s*1(?:\.0*)?\s*,"
ALLOWED = re.compile(r"Color\.(TRANSPARENT|WHITE|BLACK)\b|no-tint:|" + INK + "|" + SHEEN)
LITERAL = re.compile(r"Color\(\s*[\"\d.#]")


def main() -> int:
    bad = []
    for base in SCANNED:
        for path in sorted(base.rglob("*.gd")):
            rel = path.relative_to(ROOT).as_posix()
            if rel in EXEMPT:
                continue
            for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
                code = line.split("#", 1)[0] if "no-tint:" not in line else line
                if LITERAL.search(code) and not ALLOWED.search(line):
                    bad.append(f"{rel}:{number}: {line.strip()}")
    if bad:
        print("colours written into the UI instead of read from the theme:")
        for item in bad:
            print("  " + item)
        print(f"\n{len(bad)} line(s). Move the colour into ui/theme/palette.gd as a role.")
        return 1
    print("colour check: every UI colour comes from the theme")
    return 0


if __name__ == "__main__":
    sys.exit(main())
