<div align="center">

<img src="docs/release/art/icon-512.png" width="112" alt="Black Site 13">

# Black Site 13

**A fast sci-fi arena shooter. Fight bots on your own, or play with friends over your network or the internet.**

Phones and PCs play in the same match. One download, and it keeps itself up to date.

<img src="https://img.shields.io/badge/Godot_4.7-478CBF?style=for-the-badge&logo=godotengine&logoColor=white" alt="Godot 4.7">
<img src="https://img.shields.io/badge/GDScript-355570?style=for-the-badge&logo=godotengine&logoColor=white" alt="GDScript">
<img src="https://img.shields.io/badge/Android_10+-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Android 10+">
<img src="https://img.shields.io/badge/GitHub_Actions-2088FF?style=for-the-badge&logo=githubactions&logoColor=white" alt="GitHub Actions">
<img src="https://img.shields.io/badge/MIT-007EC6?style=for-the-badge" alt="MIT">

[Releases](https://github.com/Khaledhassan12/IONFALL/releases) · [Project plan](PLAN.md) · [Server guide](docs/server.md) · [Design decisions](docs/decisions/) · [Report an issue](https://github.com/Khaledhassan12/IONFALL/issues)

<img src="docs/media/match.jpg" width="720" alt="A match on Meridian Station">

<sub><b>Meridian Station.</b> Close quarters, a station deck, four players and their bots.</sub>

<img src="docs/media/home.jpg" width="360" alt="The home screen: Single Player, Host Game, Join Game">
<img src="docs/media/android-touch.jpg" width="360" alt="Touch controls on a phone">

<sub>The home screen, and the same game on a phone: one thumb cluster around Fire, a joystick on the left.</sub>

<img src="docs/media/lobby.jpg" width="360" alt="The multiplayer lobby">
<img src="docs/media/sniper-scope.jpg" width="360" alt="Scoping in with the Rail Sniper">

<sub>The lobby, where the host picks map, mode and match length, and the Rail Sniper's scope.</sub>

</div>

## Contents

[Why Black Site 13](#why-black-site-13) · [Tech stack](#tech-stack) · [Architecture](#architecture) · [Project structure](#project-structure) · [Get started](#get-started) · [What you can do](#what-you-can-do) · [Multiplayer](#multiplayer) · [Controls](#controls) · [Privacy](#privacy) · [Build from source](#build-from-source) · [Author](#author) · [Licence](#licence)

## Why Black Site 13

- **A full arena shooter in your pocket.** Four modes, three maps, seven weapons, sprint, slide, double jump and mantle, and a local profile with XP and unlocks.
- **Bots that put up a fight.** Four difficulties, from Easy to Insane, so there is always a match whether you are alone or filling a lobby.
- **Your friends, on whatever they have.** LAN discovery on one network, or a six-letter invite code over the internet with no port forwarding. Phones and PCs share the same matches.
- **One download, then it updates itself.** Every start asks this repository's releases whether there is a newer build.
- **No account, no analytics.** The profile lives on the phone. Nothing about you is collected.
- **Free and open.** MIT.

## Tech stack

| | Tool | Used for |
| --- | --- | --- |
| <img src="https://cdn.simpleicons.org/godotengine" width="22"> | **Godot 4.7.2-stable** | The engine: rendering, input, export to Android and desktop |
| <img src="https://cdn.simpleicons.org/godotengine" width="22"> | **GDScript** | The game: simulation, networking, UI |
| <img src="https://cdn.simpleicons.org/cplusplus" width="22"> | **C++ (GDExtension)** | The hitbox rewind extension, with a GDScript path that gives the same hits |
| <img src="https://cdn.simpleicons.org/android" width="22"> | **Android SDK + NDK** | The release build, its signing and its 16 KB page checks |
| <img src="https://cdn.simpleicons.org/epicgames" width="22"> | **Epic Online Services** | Internet play: relays and invite codes, no port forwarding |
| <img src="https://cdn.simpleicons.org/python" width="22"> | **Python** | Build tooling: layer and colour checks, texture limits, store art |
| <img src="https://cdn.simpleicons.org/githubactions" width="22"> | **GitHub Actions** | Tests, the APK and the releases |
| <img src="https://cdn.simpleicons.org/git" width="22"> | **Git + Git LFS** | Source, and the art that is too big for plain git |

## Architecture

### How a match runs

The game is a client and a server in one binary. The server owns the simulation
and steps it at a fixed 60 Hz; clients predict their own movement and are
corrected when the server disagrees.

```mermaid
flowchart TB
    subgraph host["Host (phone or PC)"]
        direction TB
        sim["Server simulation<br/>60 Hz fixed step"]
        snap["Snapshots<br/>30 Hz, delta-compressed"]
        sim --> snap
    end
    subgraph client["Every player, the host included"]
        direction TB
        input["Input"] --> pred["Client prediction<br/>and reconciliation"]
        pred --> render["Rendering and audio"]
    end
    snap -- "UDP" --> pred
    input -- "UDP" --> sim
```

### Layers

```mermaid
flowchart TB
    ui["ui<br/>menus, HUD, overlays"]
    pres["presentation<br/>visuals, audio, interpolation, input"]
    game["modes, bots, server<br/>rules, bot brains, dedicated server"]
    net["net<br/>transports, snapshots, discovery, online"]
    sim["sim<br/>tick-driven simulation"]
    core["core<br/>autoloads: settings, profile, logging, updater"]
    ui --> pres --> game --> net --> sim
    core -.-> ui
```

`sim/`, `net/`, `modes/` and `bots/` must never reference presentation code, so
the server can run headless and the simulation stays testable on its own.
`tools/check_layers.py` enforces that in CI.

### What happens in a match

```mermaid
flowchart TB
    a["Home: Single Player, Host Game, Join Game"] --> b["Lobby<br/>the host picks map, mode and length"]
    b --> c["Everyone loads the map"]
    c --> d["Match runs on the server's clock"]
    d --> e["Results, XP and unlocks<br/>saved to the local profile"]
    e --> b
```

### The updater

```mermaid
flowchart TB
    s["Game starts"] --> q["Ask GitHub for the latest release"]
    q --> n{"Newer than this build?"}
    n -- "no" --> play["Play"]
    n -- "yes" --> ask["Offer the download"]
    ask --> dl["Download, check it against the release's SHA-256"]
    dl --> inst["Install: Android opens the APK, desktop restarts into it"]
```

## Project structure

```text
IONFALL/
├── core/         autoloads: settings, profile, logging,
│                 updater, colour engine, build info
├── sim/          the simulation: fixed-step, no rendering
├── net/          transports, snapshots, discovery,
│                 online play (Epic Online Services)
├── modes/        free-for-all, team deathmatch,
│   bots/         capture the flag, co-op waves, bot brains
├── server/       the headless server bootstrap
├── presentation/ visuals, audio, interpolation, input
├── ui/           menus, HUD, overlays, themes
├── maps/         Meridian Station, Halcyon Spire,
│                 Vesper Foundry (scenes and lightmaps)
├── art/ audio/   models, textures, sound effects
├── data/         balance: weapons, movement, modes, bots
├── locale/       strings, one CSV, translated at build
├── native/       the hitbox rewind GDExtension
├── addons/       GUT (tests), the vendored EOSG, and
│                 the two export-time editor plugins
├── tools/        build, bake and release scripts
├── tests/        GUT unit tests
└── docs/         plan, decisions, server and release notes
```

## Get started

1. **Install it.** Download the APK from [Releases](https://github.com/Khaledhassan12/IONFALL/releases) on the phone and open it. Android will ask you to allow installs from your browser or file manager.
2. **Play on your own.** *Single Player*, pick a map and a bot difficulty, and start.
3. **Play with someone.** One of you taps *Host Game*; on the same network the others find it under *Join Game*. For the internet, the host shares the six-letter code the lobby gives them.

Android is the platform the releases carry. The project also exports to Linux,
Windows and the web (see [Build from source](#build-from-source)), but there are
no ready-made downloads for those here yet.

## What you can do

| | |
| --- | --- |
| **Four modes** | Free-for-all, Team Deathmatch, Capture the Flag (three captures win) and Co-op Waves (hold out for ten waves together), in matches of 5 to 20 minutes. |
| **Three maps** | *Meridian Station*, a compact station deck of close quarters; *Halcyon Spire*, an open moon platform with long sightlines; *Vesper Foundry*, a refinery yard of catwalks round a molten crucible. |
| **Seven weapons** | Pulse Rifle, Burst Rifle, Scatter Gun or Flux SMG as your primary, the Mag Pistol as sidearm, and the Rail Sniper and Arc Launcher as power weapons picked up on the map. Frag grenades and melee besides. Scope in on any gun for a tighter spread. |
| **Movement** | Sprint, slide, double jump and mantle. |
| **Bots** | Four difficulties from Easy to Insane. In multiplayer the host picks how many bots fill the match, and they give up their places as players join. |
| **LAN** | Discovery on the local network, or join by address or by scanning the host's QR code. A phone hosts up to 4 players, a PC up to 16. |
| **Internet** | *Host Game → Internet* gives a six-letter invite code; friends enter it under *Join Game*. It runs through Epic Online Services relays, so nothing needs port forwarding. Up to 8 players. |
| **Progress** | A local profile with stats, XP, levels and cosmetic unlocks. |
| **Touch controls** | A movable, resizable button layout, with aim assist you can turn off. |
| **Accessibility** | Remappable keys, hold or toggle for crouch, sprint and aim, separate sensitivities, FOV, HUD scale, captions, damage and gunfire indicators, team shapes as well as colours, reduced flashes and less camera shake. |
| **Three looks** | The gold identity, a light theme and a dark theme, or the phone's own colours from its wallpaper (Settings → Theme). |
| **It updates itself** | Settings → Game turns the check off if you would rather do it by hand. |

## Multiplayer

- **LAN:** one player picks *Host Game*; the others find it under *Join Game*, or
  join by IP or by scanning the host's QR code. The host's machine can also run
  headless as a LAN server for a machine nobody plays on
  ([docs/server.md](docs/server.md), from a desktop build).
- **Internet:** the host shares a six-letter code. Sign-in is anonymous, with a
  device ID, so there is no account to make.
- **Version:** everyone in a match needs the same version. The lobby says so
  rather than letting a mismatched build in.
- **Lobby:** the host picks the map, mode and match length, and everyone returns
  to the lobby after each match.

## Controls

| Action | Keyboard & mouse | Touch |
|---|---|---|
| Move / look | WASD / mouse | Left-side joystick / drag on the right |
| Fire / scope | Left / right mouse button | Fire button (drag it to aim too) / scope toggle |
| Jump, double jump, mantle | Space | Jump button |
| Sprint / crouch, slide | Shift / Ctrl or C | Push the joystick to the top / crouch button |
| Reload / switch weapon | R / Q, 1, 2, mouse wheel | Tap the ammo counter / tap a weapon |
| Grenade / melee / pick up | G / V or F / E | Grenade button / fire up close / pick-up button |
| Scoreboard / pause | Tab / Esc | Pause button (Android back works too) |

Keys can be remapped in **Settings → Keys**, and the touch layout can be
rearranged and resized in **Settings → Controls → Touch button layout**.

## Privacy

- **The profile never leaves the phone.** No account, no cloud save, no
  analytics, no crash reporting.
- **Two things go out, and only two.** *Check for updates* asks this
  repository's GitHub releases whether a newer build exists; internet play signs
  in anonymously to Epic Online Services with a device ID. Nothing either
  request carries says who you are.
- **A report you copy yourself.** Diagnostics can put this session's log on the
  clipboard, for an issue you choose to open.
- **LAN play stays on the LAN.** Discovery is a broadcast on your own network.

## Build from source

Black Site 13 is made with **Godot 4.7.2-stable** and GDScript. Open the project
only with that exact version ([docs/toolchain.md](docs/toolchain.md) pins the
toolchain and the export commands). Large art is in Git LFS, so install it
before cloning:

```bash
git lfs install
git clone https://github.com/Khaledhassan12/IONFALL.git
cd IONFALL
godot --headless --import                                                 # import assets
godot --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json       # unit tests
godot                                                                     # open the editor
```

The checks CI runs, and that a change should pass before it is pushed:

```bash
python3 tools/check_layers.py    # simulation/presentation split
python3 tools/check_colours.py   # no hardcoded colours
```

Releases are built by CI from a tag; `docs/release/releasing.md` has the steps.
For a desktop or web build by hand, `tools/package_release.sh` exports and zips
Linux and Windows, and the Web preset exports to a folder you serve yourself.

Internet play needs your own Epic Online Services credentials in
`eos_credentials.cfg`, which is not in the repository
([docs/online.md](docs/online.md)). Without it, builds run single player and LAN.

## Author

**Khaled Hassan** · [@Khaledhassan12](https://github.com/Khaledhassan12) · Android developer.

Ideas, bug reports and questions are welcome in [Issues](https://github.com/Khaledhassan12/IONFALL/issues).

## Licence

MIT. See [LICENSE](LICENSE). Third-party assets keep their own licences: art in
[art/ASSETS.csv](art/ASSETS.csv), audio in [audio/ASSETS.csv](audio/ASSETS.csv),
and code and tools in [licenses/THIRD_PARTY.md](licenses/THIRD_PARTY.md), with
the licence texts in `licenses/`. Most are CC0; the fonts are SIL OFL 1.1, and
the fire, jump, grenade and interact touch icons are by Delapouite and Lorc from
[game-icons.net](https://game-icons.net) under CC BY 3.0.
