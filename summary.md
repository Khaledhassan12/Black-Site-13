# Perf evidence, Tue Dec 15 13:51:38 UTC 2026

base `f23848e` -> head `af252451c15541e86fcb5756ae3e5e61db65e878`, quality `medium,msaa=1,probe=false`

## before
```
13:44:39.059 +0.368 DEBUG [settings] video applied: window (640, 360), 3D scale 0.60 (bilinear), msaa 1, fxaa false, aniso 2, lod 2.0, shadows 2048 px (soft 0), fps cap 60
13:45:27.121 +48.429 INFO  [perf] QUALITY step-down msaa=0 (p95 141.7 ms, thermal -1, headroom nan)
no PERF line
13:44:52.325 +13.634 INFO  [match] map station loaded in 64 ms (detail medium)
```
## after
```
13:48:09.522 +0.501 DEBUG [settings] video applied: window (640, 360), 3D scale 0.60 (bilinear), msaa 1, fxaa false, aniso 2, lod 2.0, shadows 256 px (soft 0), fps cap 60
13:49:53.083 +104.062 INFO  [perf] QUALITY step-down render_scale=0.5 (p95 143.8 ms, thermal -1, headroom nan, held 3 windows in a fight)
no PERF line
13:48:18.979 +9.958 INFO  [match] map station loaded in 88 ms (detail medium)
```
## Pixel difference at the same moment (RMSE, 640x360)
```
before_a vs after_a: 10595.2 (0.161672)
before_b vs after_b: 6716.56 (0.102488)
```
total 49188
drwxr-xr-x  2 runner runner     4096 Dec 15 13:51 .
drwxrwxrwt 18 root   root       4096 Dec 15 13:48 ..
-rw-r--r--  1 runner runner   214368 Dec 15 13:49 after_a.png
-rw-r--r--  1 runner runner   198640 Dec 15 13:51 after_b.png
-rw-r--r--  1 runner runner  7035973 Dec 15 13:51 after_godot.log
-rw-r--r--  1 runner runner     3457 Dec 15 13:51 after_perf.log
-rw-r--r--  1 runner runner  7131183 Dec 15 13:51 after_stdout.log
-rw-r--r--  1 runner runner   214593 Dec 15 13:46 before_a.png
-rw-r--r--  1 runner runner   195724 Dec 15 13:47 before_b.png
-rw-r--r--  1 runner runner 17551446 Dec 15 13:48 before_godot.log
-rw-r--r--  1 runner runner     1878 Dec 15 13:48 before_perf.log
-rw-r--r--  1 runner runner 17788270 Dec 15 13:48 before_stdout.log
-rw-r--r--  1 runner runner     1093 Dec 15 13:51 summary.md
