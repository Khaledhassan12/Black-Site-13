# Texture import limits: 512 for the shipped set

2026-12-15

The 31 texture `.import` sidecars listed by `tools/set_texture_limits.py` now carry `process/size_limit=512`. Godot resamples at import time, so no source art changed, and the limit comes off by deleting that line and reimporting.

Why: download size is the number that matters on mobile data, and none of these maps is read at close range except the weapon in first person.

Measured with the Godot 4.7.2 importer on this tree, no GPU involved:

| stage | imported .ctex total |
| --- | --- |
| before | 208,031,044 bytes |
| after | 162,942,276 bytes |
| drop | 45,088,768 bytes |

Those are the imported texture bytes the APK carries, not the source PNG bytes.

Visual check: `docs/perf/texture_check_before.png` and `docs/perf/texture_check_after.png` are 1280x720 Mobile-renderer captures of the operative in a T-pose and the pulse rifle, taken by `.github/workflows/texture-limits.yml` on the same runner before and after the limits were applied. PSNR between them is 41.8 dB. Under 3x zoom the only visible difference is a slightly softer set of small rivet dots on the weapon receiver; at frame size the two are indistinguishable.

What the set covers: 12 weapon and character normal maps, 8 weapon masks, 10 metal-rough/ORM maps, and the decals atlas. The six environment normal maps (props batch, crates, trim, and the station panel) stay at full size, because walls and floors are seen up close.
