# 0007: The phone measures itself when the player count is chosen

- **Status:** accepted (2026-12-15)
- **Context:** the room's capacity is the player's choice (`profile/host_cap`,
  decision 0006), but a number the device cannot carry is a match that drops
  frames before it drops players. The measurements behind the old caps are
  per device (`docs/perf/m4.md`, `docs/perf/host-caps.md`); a phone that is
  not the Mi 11X had no way to find its own. The owner's ask: when he picks a
  count, a short check runs in the background, and if the phone cannot carry
  it the number steps down to what it can, instead of standing at a number
  that stutters.

## Decision

- **`HostCapCheck` measures the device, on the menu's own 3D backdrop.** Six
  probe characters join the backdrop for a second, animated at the detail a
  host sees in a fight (`PlayerVisual.update_from`, the same call a match
  makes), and the frame time with them is compared with the frame time
  without them. Frames run uncapped and without vsync for the measurement:
  the menu's 30 fps cap and the display's refresh rate both hide the work a
  frame does. Snapshot encoding is measured in the same run
  (`Snapshot.encode`, the host's per-client cost).
- **The result is a player count, anchored to the one device whose cap was
  measured.** The Mi 11X carried 4 combatants at the 18.2 ms host budget and
  8 at p95 25.0-27.8 ms (m4.md), so one combatant cost it 1.75-2.4 ms;
  `REFERENCE_COST_MS` is 2 ms and the budget is the 8 ms four of them took.
  A device whose combatant costs half as much carries twice as many, and the
  snapshot fan-out (every client, every other tick) prices the biggest rooms.
  The check is therefore a scaling of the measured cap, not a new absolute:
  the number means what the numbers in `docs/perf/` mean.
- **A pick over the measured count lands on the measured count**, not on a
  floor of its own: 20 becomes 18 when the phone carries 18. The screen says
  what was measured, in the row under the setting, and the setting keeps an
  entry for the exact number (`Settings.host_cap_choices`).
- **The result is saved for the device** (`user://host_cap.cfg`: device,
  quality preset, frame cap, render scale, shadows, thermal status, count).
  It runs again when the player changes the count himself, and it is not
  trusted when it no longer describes the phone: another device, another
  preset or frame cap, or a phone that is now at moderate thermal pressure or
  worse when it was measured cool. Heat is what turns a 16 into an 8, and a
  number measured on a cool phone does not outlive the cool phone.
- **Where the check cannot run, the pick stands.** The settings screen opened
  from a match has no backdrop to measure on, so the row says so and nothing
  changes.

## What this does not do

- It does not measure the simulation tick's share of a combatant (the host's
  physics cost). The visual and snapshot costs are what the frame budget in
  `docs/perf/` was spent on, and what the notes name.
- It does not watch a running match. A phone that slows down after the
  measurement is still caught by the adaptive quality governor (PLAN §3.10),
  which steps the frame cost down; the count itself is re-measured the next
  time the player changes it.
- It does not run on a device whose frame is bound by something other than
  the combatants: below `NOISE_MS` the added characters cost nothing
  measurable, the check reports the wire's bound, and the pick stands.
