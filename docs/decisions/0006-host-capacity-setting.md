# 0006: The room's capacity is a setting, not a constant

- **Status:** accepted (2026-12-15), amended 2026-12-16: the default is per
  platform (8 on a desktop, 4 on a phone), not one number for every device
- **Context:** `Protocol.MAX_PEERS = 16` was doing two jobs at once: the
  wire's bound on a lobby, roster or beacon, and the policy cap on how many
  players a room holds. A phone host could not raise its room past
  `MatchConfig.PHONE_HOST_CAP` (4) without a code change, and the number was
  the same for every device. The owner's ask: the ceiling should not box him
  in. The room's size is his to choose, and Android is what he plays.

## Decision

- **`Protocol.MAX_PEERS` is the wire's bound: 64.** Roster, lobby and beacon
  counts are u8, and the EOS lobbies we host through stop at 64
  (`net/online/eos_backend.gd`), so 64 is the most the protocol carries
  without a format change. It is not a room size.
- **The room's capacity is `profile/host_cap`** (`core/settings.gd`), read by
  `MatchConfig.host_capacity()` and clamped to `2..Protocol.MAX_PEERS` at
  every boundary (the `--host-cap` dev argument, the lobby's `max_players`,
  the discovery beacon, the dedicated server's `--max-combatants`).
  It ships at **8 on a desktop, the host counted**: eight people in the room,
  the host and seven others, and seven bots in single player. **On a phone it
  ships at 4**, the number the one phone whose host cost was measured carried
  (the Mi 11X held 4 at the host's frame budget and dropped to p95 25.0-27.8 ms
  at 8, `docs/perf/m4.md`), so the setting never makes a phone's first room
  bigger than it was before the setting existed. A phone that carries more
  raises the number, and the device check measures where it lands (decision
  0007). The default is `Settings.default_host_cap()`; nothing in it is a
  limit.
- **Settings › Game › "Players in a room you host (you are one of them)"** is
  where the player changes it: 2, 4, 6, 8, 10, 12, 16, 20, 24, 32, 48, 64.
- **`Protocol.VERSION` 11 → 12.** A lobby message carries its own `max`, and
  a build that predates the setting refuses more than 16 members as
  malformed, so the handshake version moves and an older build refuses the
  join cleanly instead of misreading the room.
- **`MAX_RESULT_ROWS` follows the bound** (`MAX_PEERS * 2`): a full room plus
  a row for every bot that gave way to a joining player has to fit the
  results message. Results refusing more rows than `MAX_PEERS` was the crash
  in `docs/perf/host-caps.md`.
- **The platform caps are gone** (`PHONE_HOST_CAP` 4, `PC_HOST_CAP` 16,
  `PC_ONLINE_HOST_CAP` 8). The measurements behind them stay where they were
  made: `docs/perf/m4.md` (the Mi 11X failed 8 combatants as a host, p95
  25–28 ms) and `docs/perf/host-caps.md` (the Iris Xe laptop carried 16 on
  LAN). They are guidance for picking the number on a given device, not code.

## What this does not do

- The host still relays every player to every client, and still simulates
  every player. A room past what the device's frame budget carries drops
  frames before it drops players. The measurements above are the honest
  ceiling per device until per-client visibility (interest management) and a
  per-device capacity test land.
- Nothing was measured on a phone at 8. 8 is the desktop default; a phone
  starts at the 4 its measurement carried, and the device check moves it from
  there.
- The dedicated server keeps its own capacity (`--max-combatants`, 16 by
  default) because it is a different machine with a different budget, and it
  is PC-side, out of scope for the Android work this decision came from.
