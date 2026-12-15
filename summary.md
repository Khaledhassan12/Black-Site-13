# Perf evidence, Tue Dec 15 13:36:18 UTC 2026

base `f23848e` -> head `de773f63776f7a61b62a98b2397ddca6e5e28e2a`, quality `medium,msaa=1,probe=false`

## before
```
13:29:19.433 +0.355 DEBUG [settings] video applied: window (640, 360), 3D scale 0.60 (bilinear), msaa 1, fxaa false, aniso 2, lod 2.0, shadows 2048 px (soft 0), fps cap 60
13:30:04.160 +45.082 INFO  [perf] QUALITY step-down msaa=0 (p95 98.1 ms, thermal -1, headroom nan)
no PERF line
13:29:30.490 +11.412 INFO  [match] map station loaded in 36 ms (detail medium)
```
## after
```
13:32:49.990 +0.426 DEBUG [settings] video applied: window (640, 360), 3D scale 0.60 (bilinear), msaa 1, fxaa false, aniso 2, lod 2.0, shadows 256 px (soft 0), fps cap 60
13:33:56.923 +67.358 INFO  [perf] QUALITY step-down render_scale=0.5 (p95 141.7 ms, thermal -1, headroom nan, held 2 windows in a fight)
no PERF line
13:32:56.994 +7.430 INFO  [match] map station loaded in 71 ms (detail medium)
```
## Pixel difference at the same moment (RMSE, 640x360)
```
before_a vs after_a: 9607.16 (0.146596)
before_b vs after_b: 10589.1 (0.161579)
```
total 39460
drwxr-xr-x  2 runner runner     4096 Dec 15 13:36 .
drwxrwxrwt 18 root   root       4096 Dec 15 13:32 ..
-rw-r--r--  1 runner runner   187310 Dec 15 13:34 after_a.png
-rw-r--r--  1 runner runner   167289 Dec 15 13:36 after_b.png
-rw-r--r--  1 runner runner 13094866 Dec 15 13:36 after_godot.log
-rw-r--r--  1 runner runner     3548 Dec 15 13:36 after_perf.log
-rw-r--r--  1 runner runner 13271542 Dec 15 13:36 after_stdout.log
-rw-r--r--  1 runner runner   220618 Dec 15 13:30 before_a.png
-rw-r--r--  1 runner runner   216291 Dec 15 13:32 before_b.png
-rw-r--r--  1 runner runner  6565070 Dec 15 13:32 before_godot.log
-rw-r--r--  1 runner runner     1852 Dec 15 13:32 before_perf.log
-rw-r--r--  1 runner runner  6653832 Dec 15 13:32 before_stdout.log
-rw-r--r--  1 runner runner     1091 Dec 15 13:36 summary.md
