# Texture import limits: 512 for the shipped set

2026-12-15

25 texture `.import` sidecars now carry `process/size_limit=512`. The list lives in `tools/set_texture_limits.py`. Godot resamples at import time, so no source art changed, and a file comes back to its old size by setting the field to its previous value and reimporting.

Why: download size is what matters on mobile data, and none of these maps is read at close range except the weapon in first person.

Measured with the Godot 4.7.2 importer on this tree, no GPU involved:

| stage | imported .ctex total |
| --- | --- |
| before | 208,031,044 bytes |
| after | 169,233,732 bytes |
| drop | 38,797,312 bytes |

Those are the imported texture bytes the APK carries, not the source PNG bytes.

Visual check: `docs/perf/texture_check_before.png` and `docs/perf/texture_check_after.png` are 1280x720 Mobile-renderer captures of the operative in a T-pose and the pulse rifle, taken by `.github/workflows/texture-limits.yml` on the same runner before and after the limits were applied. PSNR between them is 41.8 dB. Under 3x zoom the only visible difference is a slightly softer set of small rivet dots on the weapon receiver; at frame size the two are indistinguishable.

What the set covers: 8 weapon normal maps, 4 character normal maps, 8 weapon mask maps, 4 character metalness/roughness maps, and the decals atlas.

Not in the set: the six environment normal maps and the six environment metalness/roughness maps (props batch, crates, trim, station panel). Walls, floors and props are what a player stands next to, so they keep their import size.

## What this changes for the character tiers

Characters have three quality tiers (`presentation/characters/meshy_rig.gd`): high 2K, medium 1K, low 512 with no normal map. The medium tier reads `<character>_normal_1k.png` and `<character>_mr_1k.png`, and those two files per character are in this set, so the medium tier now imports at 512. Android builds leave the 2K textures out, so high detail falls back to medium there and Android characters render with 512 maps.

`tests/unit/test_reduced_mesh.gd` records that: it asserts 512 for the medium normal, where it used to assert 1024. The captures above are that exact case, and they show no visible difference at 1280x720.
