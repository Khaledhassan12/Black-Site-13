# 0007: The colour engine - Gold, Follow System, Morning and Night

- **Status:** accepted (2026-12-16)
- **Context:** the 13B gold palette (commit 23f42bc) lived as constants in
  `ui/theme/ui_style.gd` and every screen read them directly. That made gold
  the only look the game could have: a second theme would have meant a second
  set of constants and a sweep of every widget, and the owner asked for a
  colour engine instead - Follow System (the phone's own colours), Morning
  (light) and Night (dark), each with the accents he named.
- **The owner's words, in translation:** a new option in the settings list for
  the colour engine; "Follow System" matches the phone's system colours
  completely; "Morning" is the light mode, white, with green, yellow, red and
  black; "Night" is the dark mode, black, with green, white, yellow and red.

## Decision

- **Colours are roles, not constants.** `ui/theme/palette.gd` is one theme:
  `bg`, `deep`, `panel`, `panel_light`, `overlay`, `line`, `accent`,
  `accent_deep`, `accent_ink`, `on_accent`, `secondary`, `text`, `text_dim`,
  `highlight`, `shadow`, `warn`, `danger`, `good`, `shield`, `health`,
  `team_plate` and `glow`. `UiStyle` builds the project Theme from it, and
  `UiStyle.set_palette()` swaps the palette and the Theme together. No file
  under `ui/`, `game/` or `modes/` writes a colour of its own:
  `tools/check_colours.py` fails the build on one (CI runs it beside the layer
  check).
- **The list is Gold, Follow System, Morning, Night.** Gold stays, first
  and default, because a player who picks Morning has to be able to get back
  to the brand theme. Morning and Night are built by one rule set
  (`ThemeCatalogue.derive`) from their own base colour and accent: surfaces,
  text and status colours are OKLab tonal steps of that pair, so no gold value
  survives inside them. The brand palette pins its supporting roles by hand,
  because it is designed rather than derived.
- **Follow System is Material 3 dynamic colour, not an approximation.**
  Android 12+ publishes the wallpaper seed's tonal palettes as
  `android.R.color.system_accent1_*`, `system_accent2_*`, `system_accent3_*`,
  `system_neutral1_*` and `system_neutral2_*`, the same resources Material's
  own `DynamicColors` reads. Godot cannot reach them: `DisplayServer.get_accent_color()`
  on Android resolves the app theme's `colorAccent`, and the app theme Godot
  generates is `Theme.DeviceDefault.NoActionBar`, whose accent is the device's
  default, not the wallpaper's. So `addons/blacksite13_android/plugin.gd` writes a
  small Java class (`com.godot.game.BlackSite13SystemColors`) into the generated
  Android build at export time, and `core/system_colors.gd` calls it through
  `JavaClassWrapper`. The palettes map onto the game's roles by Material 3's
  own role picks: primary from accent1 tone 40/80, surfaces from the neutral
  ramp, on-colours from the opposite end of the same ramp. Android publishes
  every tenth tone, so the in-between surface tones are interpolated in OKLab
  between the two it does give.
- **Three states, and the screen says which.** `wallpaper` (the phone's real
  Material You palettes), `accent` (one colour the system reports, which is
  what a phone below Android 12 or a desktop gives) and `none` (the platform
  reports nothing, so Follow System falls back to the gold theme and says so).
  Settings > Appearance prints it in plain words: "From your wallpaper",
  "From your system accent", "This device does not share its colours".
- **A change is one step, and it survives a restart.** The setting is
  `appearance/mode` and `appearance/accent` in `user://settings.cfg`. A pick
  writes the setting, rebuilds the Palette and the Theme, repaints the tree and
  then emits `ColorEngine.changed`; widgets that cached a colour at build time
  (the settings screen's own panel, the kill feed's row box, the match banner
  and the HUD's damage vignette) re-apply it on that signal or on
  `NOTIFICATION_THEME_CHANGED`. Nothing is left on the old palette, mid-match
  included.
- **Team colours are never recoloured.** A team has to look like itself in
  every theme. Anything team-coloured on a panel is drawn on the theme's
  `team_plate` (a dark plate in the theme's own hue; the brand pins it to
  #14100A), and the plate is what the contrast is measured against. The 3D
  world keeps the raw colour, where the lighting is the theme.
- **The floors are a test, not a promise.** `tests/unit/test_theme_contrast.gd`
  asserts, for every theme the player can pick plus Follow System on five
  wallpapers in both variants: every label role at 4.5:1 or better on the
  panel, text on an accent fill at 4.5:1 or better, every team colour at 3:1
  or better on the team plate, and no two teams closer than 0.06 in OKLab.

## The table

Body text, dim text, the accent as a label, text on an accent fill, and the
three status colours, each against its own theme's panel; then the team
colours against the team plate. Measured by `tools/theme_table.gd`.

| theme | text | dim | accent label | on accent | warn | danger | good | health |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| blacksite13/gold dark | 16.51 | 6.87 | 11.81 | 13.56 | 10.01 | 5.19 | 9.34 | 16.51 |
| morning/green light | 15.81 | 7.08 | 4.90 | 5.35 | 5.17 | 5.99 | 5.17 | 15.81 |
| morning/yellow light | 15.81 | 7.09 | 5.71 | 13.15 | 5.16 | 5.97 | 5.16 | 15.81 |
| morning/red light | 15.80 | 7.11 | 5.11 | 5.62 | 5.13 | 5.95 | 5.13 | 15.80 |
| morning/black light | 15.80 | 7.09 | 16.82 | 18.42 | 5.16 | 5.97 | 5.16 | 15.80 |
| night/green dark | 18.18 | 7.88 | 11.73 | 11.77 | 11.72 | 8.49 | 12.58 | 18.18 |
| night/white dark | 18.09 | 7.84 | 19.13 | 19.19 | 11.72 | 8.50 | 12.58 | 18.09 |
| night/yellow dark | 18.10 | 7.84 | 14.84 | 14.88 | 11.72 | 8.50 | 12.58 | 18.10 |
| night/red dark | 18.00 | 7.78 | 6.56 | 6.58 | 11.72 | 8.50 | 12.59 | 18.00 |
| system light | 18.54 | 12.30 | 9.40 | 10.43 | 5.09 | 5.89 | 5.09 | 18.54 |
| system dark | 16.06 | 10.89 | 10.64 | 9.70 | 11.41 | 8.27 | 12.25 | 16.06 |
| system light | 18.54 | 12.30 | 8.81 | 9.79 | 5.09 | 5.89 | 5.09 | 18.54 |
| system dark | 16.05 | 10.88 | 10.47 | 9.45 | 11.41 | 8.27 | 12.25 | 16.05 |
| system light | 18.55 | 12.27 | 7.98 | 8.86 | 5.09 | 5.90 | 5.09 | 18.55 |
| system dark | 16.09 | 10.92 | 11.37 | 10.00 | 11.40 | 8.26 | 12.24 | 16.09 |
| system light | 18.55 | 12.28 | 8.34 | 9.26 | 5.09 | 5.90 | 5.09 | 18.55 |
| system dark | 16.07 | 10.90 | 10.82 | 9.63 | 11.40 | 8.27 | 12.24 | 16.07 |

| theme | team colours on the team plate (min / worst team) | pairs closer than 0.06 |
| --- | --- | --- |
| blacksite13/gold dark | 5.37 (red) | none |
| morning/green light | 5.11 (red) | none |
| morning/yellow light | 5.14 (red) | none |
| morning/red light | 5.17 (red) | none |
| morning/black light | 5.13 (red) | none |
| night/green dark | 5.10 (red) | none |
| night/white dark | 5.13 (red) | none |
| night/yellow dark | 5.13 (red) | none |
| night/red dark | 5.17 (red) | none |
| system light | 5.16 (red) | none |
| system dark | 5.14 (red) | none |
| system light | 5.15 (red) | none |
| system dark | 5.15 (red) | none |
| system light | 5.12 (red) | none |
| system dark | 5.11 (red) | none |
| system light | 5.13 (red) | none |
| system dark | 5.13 (red) | none |

Morning's yellow is the one accent that needs two steps: the fill stays
#FFC400 with black text on it (13.15:1), and labels in that accent use a
darkened #7A5C00 (5.71:1), because no yellow reads at 4.5:1 on white.

## The name is a ladder, not one string

The game is **Black Site 13**. It shipped under a different name until
2026-12-16, and that name no longer appears anywhere in this repository. One
name does not fit every surface, so there are five forms, all in
`locale/strings.csv` so they are translatable and changeable in one place.
Nothing writes the name as a literal.

| form | key | reads | where |
| --- | --- | --- | --- |
| Full | `NAME_FULL` | Black Site 13 | store listing, splash, About, the settings preview card, anything with room |
| Medium | `NAME_MEDIUM` | BSite 13 | where the full name would truncate, including the Android launcher label (`package/name`): a launcher truncates under the icon at roughly 11–12 characters |
| Short | `NAME_SHORT` | BSite | tight chrome, headers, the version line |
| Compact | `NAME_COMPACT` | BS13 | where two letters and two digits fit and nothing else does |
| Mark | `NAME_MARK` | 13B | the logo, the icon and the splash artwork. Drawn and approved: do not redraw it |

Three names in the project are not the game's, and each one is deliberate:
- the Android applicationId is `io.github.khaledhassan.blacksite13`. It did
  change with the rename (the game was not published, so no install was
  stranded); it must not change again, because a published package id cannot.
- the release signing certificate's subject still reads `O=Lunavael Studios`.
  That is baked into a certificate that has already signed every install: it
  cannot change without a new key, and no installed copy could take a build
  from a new key as an update. It stays until the app moves to Play App
  Signing.
- the repository was renamed to `Black-Site-13` on 16 Dec 2026. The updater's
  repository constant, the release URLs and the Pages address moved with it,
  and GitHub redirects the old ones. The fork line on the repository page still
  reads "forked from Lunavael-Studios/IONFALL", which is the upstream project's
  name and not ours to change. `UpdateLogic.ASSET_PREFIXES` keeps `ionfall-`
  beside `blacksite13-` on purpose: a 1.0.3 install looks for that prefix, and
  the v1.0.4 release still carries it.

Everything inside the repository says `blacksite13`: the file paths, the
package directories, the class names, the native library, the deep-link
scheme, the environment variables and the theme mode id.

## What this does not do

- The Java bridge has not run on a phone here. It is compiled into the
  generated Android build at export time and reached through
  `JavaClassWrapper`; the GDScript side falls back to the device accent if the
  class is missing or the platform is below Android 12, and the settings
  screen reports which of the three states it is in. A phone with Android 12
  or newer is what proves the wallpaper path.
- Follow System re-reads the platform's colours when the app comes back to the
  foreground, which is when a new wallpaper is picked up. Godot has no
  wallpaper-changed signal, so a live change while the game is in front is not
  seen until the next return.
- The engine does not theme the 3D world: maps, characters and effects keep
  their own materials. That is the art, not the UI.
- The default theme is unchanged from 13B: its roles are the values commit
  23f42bc shipped, so the gold look is what it was.
