# 0008: The launcher icon that follows the theme

- **Status:** accepted (2026-12-17)
- **Context:** the app had one launcher icon, the 13B mark in gold, and the
  colour engine (decision 0007) gave the player four themes. The owner asked
  for the icon on the home screen to be the colour he picked, and approved the
  cost: on Android an icon belongs to the component the launcher starts, so
  changing it means enabling one `activity-alias` and disabling another, and
  some launchers drop the icon off the home screen when that happens. It has to
  be tried on a real phone before it is trusted.

## Decision

- **Three variants, not nine.** The icon follows the theme, not the accent:
  Gold (the brand), Morning and Night. Morning alone names four accents and
  Night four more, so an icon per accent would be nine components to keep in
  step, nine icon sets to draw and a switch on every accent tap. Follow System
  has no icon of its own: it resolves to Morning on a light phone and Night on
  a dark one, which is what the player is looking at.
- **Android's own mechanism.** `addons/blacksite13_android/plugin.gd` adds
  three `activity-alias` elements to the generated manifest
  (`.BlackSite13Gold`, `.BlackSite13Morning`, `.BlackSite13Night`), each with
  its own icon and the same `MAIN`/`LAUNCHER` intent filter. Gold ships
  `android:enabled="true"` and points at `@mipmap/icon`, exactly what the
  export presets build, so a fresh install shows the icon the app has always
  had; the other two ship disabled. `package/show_in_app_library` is off in the
  Android presets, so Godot's own `.GodotAppLauncher` alias is not a fourth
  launcher entry.
- **The entries start a trampoline, not the game.** Each alias targets
  `BlackSite13LauncherEntry`, a `Theme.NoDisplay` activity that starts
  `GodotApp` and finishes. This is the part that makes the feature safe: while
  an alias is the entry the player tapped, that alias is the task's root, and
  disabling the root finishes the task - so a theme switch from the settings
  screen would close the game. With the trampoline the task is rooted in
  `GodotApp`, which is never disabled, and a switch only moves the entry.
  It forwards the launch intent whole, because Godot reads the restart
  arguments off it (a renderer change restarts the app through that path).
  Measured on a POCO device on HyperOS in expo/exact#1586: with the aliases
  pointing straight at the activity the app was stopped 1.2 s after the switch;
  through a trampoline nothing happened to the running app, and the launcher
  moved the icon to the same home-screen cell about 2.5 s later.
- **Exactly one is enabled, and the default is the fallback.**
  `core/launcher_icon.gd` resolves the theme to a variant and calls one Java
  method (`com.godot.game.BlackSite13LauncherIcon.apply`). That method enables
  the wanted alias first and disables the others after, so a launcher reading
  the package between the two calls never finds nothing enabled; it skips a
  component that is already in the wanted state, because every change is what
  can move the icon; and it answers `false` instead of throwing when the
  platform refuses. An unknown mode, a build without the class, and a refused
  call all leave the Gold icon.
- **The state is the platform's, and it is re-asserted.** The enabled alias
  lives in the package manager, so it survives a restart; `ColorEngine` calls
  the switch at start and on every theme change anyway, so a state left wrong
  by an older build corrects itself on the next launch.
- **The art is the settled mark, recoloured.** `art/icon/themes/<variant>/`
  holds `background.svg`, `foreground.svg` (the 13B vector, geometry
  unmodified), `icon.svg` (background plus 13B, the legacy icon) and
  `small.svg` (the 13 alone). Each colour keeps its place on the gold art's own
  ramps and is re-expressed on the theme's: surfaces between `bg` and 40% of
  the way to the accent, the mark, ring and stars at the accent itself, in
  OKLab. Morning is `#FFFFFF` with `#1E7A45`, Night is `#000000` with
  `#3DDC84`: each mode's `bg` and its first accent, the same pair
  `ThemeCatalogue` derives the theme from.
- **The mipmaps are built at export time, not committed.** The generated build
  template is rewritten on every export, so the plugin renders the variants'
  mipmaps from those SVGs into `android/build/res` beside the ones Godot writes
  for the default icon: legacy icons at 48-192 px, adaptive foreground and
  background layers at 108-432 px, an `mipmap-anydpi-v26/icon_<variant>.xml`
  per variant, and the 32 px `drawable-mdpi/icon_13_<variant>.png`. The agreed
  small-size rule is applied there: 13B at 48 px and above, the 13 alone below.
- **The monochrome layer is kept.** Each variant's adaptive icon carries the
  `<monochrome>` tag pointing at the same `@mipmap/icon_monochrome` the default
  icon uses, so Android 13+ themed icons draw the silhouette, not the colour.

## What this does not do

- **It has not run on a phone.** The aliases and the trampoline compile into
  the app and the GDScript falls back cleanly, but three things can only be
  answered on a real device: whether the launcher keeps the icon in place,
  whether it needs a moment or a launcher restart, and whether the launch path
  through the trampoline behaves. The test is: install, look at the icon, pick
  Morning, then Night, then Gold, and look again after each.
- **A launcher that removes rather than moves the icon will lose it.** The
  measured device moved it to the same cell; launchers that delete the entry
  and do not re-add it are the known cost the owner accepted.
- **A later version must not drop a variant.** Per-component state survives an
  update, so an install whose chosen alias disappears in the next version can
  end up with no launcher entry at all (expo/exact#1586, finding 9). If a
  variant is ever removed, its alias must stay in the manifest, disabled.
- **It is not per accent.** Morning's yellow and Night's red give the same
  icon as that mode's green. Nine variants would be the alternative.
- **A themed-icon launcher shows the silhouette, not the colour.** On Android
  13+ with themed icons on, every variant looks the same, because the system
  draws the monochrome layer. That is the platform's rule, not a defect.
- **The store icon stays gold.** `docs/release/art/icon-512.png` and the
  feature graphic are the listing's art and do not follow a player's setting.
