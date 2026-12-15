# Perf evidence, Tue Dec 15 13:51:03 UTC 2026

base `f23848e` -> head `af252451c15541e86fcb5756ae3e5e61db65e878`, quality `main`

## before
```
13:44:04.206 +0.488 DEBUG [settings] video applied: window (640, 360), 3D scale 1.00 (bilinear), msaa 1, fxaa false, aniso 3, lod 1.0, shadows 4096 px (soft 2), fps cap 60
13:46:25.021 +141.299 INFO  [perf] QUALITY step-down msaa=0 (p95 146.7 ms, thermal -1, headroom nan)
no PERF line
13:44:25.564 +21.846 INFO  [match] map station loaded in 57 ms (detail high)
```
## after
```
13:47:36.190 +1.078 DEBUG [settings] video applied: window (640, 360), 3D scale 1.00 (bilinear), msaa 1, fxaa false, aniso 3, lod 1.0, shadows 4096 px (soft 2), fps cap 60
no step-down line
no PERF line
13:47:52.922 +17.810 INFO  [match] map station loaded in 161 ms (detail high)
```
## Pixel difference at the same moment (RMSE, 640x360)
```
before_a vs after_a: 9023.58 (0.137691)
before_b vs after_b: 9503.4 (0.145013)
```
total 5068
drwxr-xr-x  2 runner runner    4096 Dec 15 13:51 .
drwxrwxrwt 18 root   root      4096 Dec 15 13:47 ..
-rw-r--r--  1 runner runner  260358 Dec 15 13:49 after_a.png
-rw-r--r--  1 runner runner  221322 Dec 15 13:50 after_b.png
-rw-r--r--  1 runner runner    6486 Dec 15 13:51 after_godot.log
-rw-r--r--  1 runner runner    3170 Dec 15 13:51 after_perf.log
-rw-r--r--  1 runner runner    6516 Dec 15 13:51 after_stdout.log
-rw-r--r--  1 runner runner  320710 Dec 15 13:45 before_a.png
-rw-r--r--  1 runner runner  255625 Dec 15 13:47 before_b.png
-rw-r--r--  1 runner runner 2025292 Dec 15 13:47 before_godot.log
-rw-r--r--  1 runner runner    1697 Dec 15 13:47 before_perf.log
-rw-r--r--  1 runner runner 2052812 Dec 15 13:47 before_stdout.log
-rw-r--r--  1 runner runner     951 Dec 15 13:51 summary.md
