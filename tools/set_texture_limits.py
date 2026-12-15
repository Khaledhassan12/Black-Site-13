#!/usr/bin/env python3
"""Sets process/size_limit in the .import files of the textures we ship smaller.

The importer downscales to that limit on reimport, so the APK carries a smaller
texture and nothing in art/ moves. Passing 0 puts the field back, which is how a
file is reverted.

    tools/set_texture_limits.py 512        # shrink the listed files
    tools/set_texture_limits.py 0          # put them all back

Why these files and not others: weapons and characters are seen at arm's length
in play, so half resolution does not show; the environment normal maps are walls
and crates a player stands next to, so they keep their size and are not in the
list at all.
"""

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# The measured set (docs/perf/textures.md): 12 weapon and character normal maps,
# 8 weapon mask maps, 10 metalness/roughness maps, the decals atlas.
FILES = [
    # weapon normal maps
    "art/weapons/ionfall/arc_launcher_normal.jpg",
    "art/weapons/ionfall/burst_rifle_normal.jpg",
    "art/weapons/ionfall/flux_smg_normal.jpg",
    "art/weapons/ionfall/frag_grenade_normal.jpg",
    "art/weapons/ionfall/mag_pistol_normal.jpg",
    "art/weapons/ionfall/pulse_rifle_normal.jpg",
    "art/weapons/ionfall/rail_sniper_normal.jpg",
    "art/weapons/ionfall/scatter_gun_normal.jpg",
    # character normal maps
    "art/characters/meshy/operative/operative_normal_1k.png",
    "art/characters/meshy/sentinel/sentinel_normal_1k.png",
    "art/characters/meshy/spacer/spacer_normal_1k.png",
    "art/characters/meshy/vanguard/vanguard_normal_1k.png",
    # weapon mask maps
    "art/weapons/ionfall/arc_launcher_Image_1.jpg",
    "art/weapons/ionfall/burst_rifle_Image_1.jpg",
    "art/weapons/ionfall/flux_smg_Image_1.jpg",
    "art/weapons/ionfall/frag_grenade_Image_1.jpg",
    "art/weapons/ionfall/mag_pistol_Image_1.jpg",
    "art/weapons/ionfall/pulse_rifle_Image_1.jpg",
    "art/weapons/ionfall/rail_sniper_Image_1.jpg",
    "art/weapons/ionfall/scatter_gun_Image_1.jpg",
    # metalness and roughness
    "art/characters/meshy/operative/operative_mr_1k.png",
    "art/characters/meshy/sentinel/sentinel_mr_1k.png",
    "art/characters/meshy/spacer/spacer_mr_1k.png",
    "art/characters/meshy/vanguard/vanguard_mr_1k.png",
    "art/environment/scifi/T_Props_Batch1_ORM.png",
    "art/environment/scifi/T_Props_Crates_ORM.png",
    "art/environment/scifi/T_Trim_01_ORM.png",
    "art/environment/scifi/T_Trim_02_ORM.png",
    "art/environment/scifi/T_Trim_03_ORM.png",
    "art/textures/station_panel_orm.png",
    # decals
    "art/environment/scifi/T_Decals.png",
]

FIELD = "process/size_limit="


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: set_texture_limits.py <size|0>", file=sys.stderr)
        return 2
    limit = sys.argv[1]
    if not limit.isdigit():
        print("size must be a number of pixels, or 0 for no limit", file=sys.stderr)
        return 2

    changed, same, missing = [], [], []
    for rel in FILES:
        path = ROOT / (rel + ".import")
        if not path.is_file():
            missing.append(rel)
            continue
        lines = path.read_text(encoding="utf-8").splitlines(keepends=True)
        hits = 0
        for i, line in enumerate(lines):
            if line.startswith(FIELD):
                hits += 1
                new = FIELD + limit + "\n"
                if line != new:
                    lines[i] = new
        if hits != 1:
            # A file with no field, or two, is not what this expects: stop
            # rather than guess which one the importer reads.
            print(f"error: {rel}.import has {hits} '{FIELD.strip()}' lines", file=sys.stderr)
            return 1
        text = "".join(lines)
        if text == path.read_text(encoding="utf-8"):
            same.append(rel)
        else:
            path.write_text(text, encoding="utf-8")
            changed.append(rel)

    print(f"limit {limit}: changed {len(changed)}, already set {len(same)}, missing {len(missing)}")
    for rel in changed:
        print(f"  set  {rel}")
    for rel in missing:
        print(f"  MISSING {rel}", file=sys.stderr)
    if missing:
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
