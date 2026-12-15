# Adaptive quality: step order and when a step lands (2026-12-15)

The governor (`AdaptiveQuality`, PLAN §3.10) lowered MSAA first. Godot recompiles
its pipelines the moment `Viewport.msaa_3d` changes, and on the Mi 11X a compile
burst is what a hitch is made of: every hitch in the M4 log came with
`pipelines[spec+N]` (m4.md), and glow was already taken out of the step-down for
the same reason. So the governor's first move could cost the player the frame it
was trying to save. It also landed whenever the 30 s window closed, fight or no
fight, and a step changes what is on screen.

## What changed

- Order: render scale (0.1 steps down to 0.5), then effects density, then sun
  shadows, then MSAA off last. Render scale is the one step that recompiles
  nothing. A mode the player picked in Video > Anti-aliasing is still never
  touched, and glow is still left alone.
- A step waits for a lull. The match feeds the governor `in_combat`: true until
  `FIGHT_QUIET_SECONDS` (6 s) after the last hit the local player dealt or took.
  While a fight is on, the step is held for up to `DEFER_WINDOWS` (3 windows,
  30 s) and then taken anyway, so a long fight cannot leave the phone slow for
  good. A step that was held says so in its log line
  (`held 2 windows in a fight`), which is what the soak below reads.

## How it was measured

The same match on the phone quality path, twice, from the same tree with and
without the change: `--quality medium,msaa=1,probe=false` (phone Medium: 0.6
render scale, no shadows, 2× MSAA, no reflection probe), offline Station FFA
with 3 bots on autopilot, `--play --autopilot --perf-log --no-warmup`. Rendered
with the game's own Mobile renderer on Mesa lavapipe (software Vulkan) under
Xvfb at 640×360, about 3.5 minutes per side, the same way
rendering-pass.md did its before/after.

**Frame times here are a CPU rasterizer's, not a phone's.** They show that the
governor stepped and in what order, not how fast the game runs.

### Steps taken, before (f23848e)

```
13:30:04 QUALITY step-down msaa=0 (p95 98.1 ms)
13:30:55 QUALITY step-down render_scale=0.5 (p95 108.3 ms)
13:31:46 QUALITY step-down effects=0.4 (p95 83.3 ms)
```

The first thing given up was MSAA: the step that recompiles pipelines. It landed
45 s into the match, which in an autopilot match is in the middle of a fight.

### Steps taken, after

```
13:33:56 QUALITY step-down render_scale=0.5 (p95 141.7 ms, held 2 windows in a fight)
13:35:10 QUALITY step-down effects=0.4 (p95 139.9 ms, held 2 windows in a fight)
13:36:13 QUALITY step-down msaa=0 (p95 139.0 ms, held 1 windows in a fight)
```

Render scale first, MSAA last, and every step waited: the first one was due 30 s
into the match and landed 60 s in, after two 10 s windows of fighting.

PERF lines from the same runs (`docs/perf/m4.md`'s format): the before run held
11.0 fps / p95 120.5 ms / gpu_p50 73.9 ms at 0.6 scale, the after run 9.9 / 140.5
/ 75.3 at 0.5. Two runs of the same software renderer, so the difference is the
scene, not the change.

## The shadow atlas: measured, and there was nothing to save

The second item from the performance review was the 2048 directional shadow
atlas on phone Medium, where shadows are off. Setting it to 256 while shadows
are off was tried and measured on the same runs: the engine then asks for
`shadows 256 px` instead of `shadows 2048 px` (its own `video applied` line), and
the reported texture memory did not move: 284–287 MiB in every PERF line of both
runs. Godot creates the directional shadow atlas when a shadow-casting light
first needs it, so with `shadows` off nothing is allocated whatever size is set.
The change was reverted rather than kept as a no-op; the atlas sizing is
unchanged.

## On the phone

1. Mi 11X, Medium, a 20-minute soak in combat (m4.md's setup) with
   `--perf-log`. Expect the first `QUALITY step-down` line to be
   `render_scale=…` and to read `held N windows in a fight`, and MSAA to be the
   last line if the run reaches it.
2. The same soak with the hitch log: a step-down should no longer be followed by
   a `pipelines[spec+N]` burst. Before this change the first step-down was the
   MSAA change itself.
