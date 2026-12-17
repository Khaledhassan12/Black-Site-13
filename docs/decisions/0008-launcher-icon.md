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
- **Android's own mechanism.** `addons/blacksite13_android/plugin.gd` adds two
  `activity-alias` elements to the generated manifest
  (`.GodotAppLauncherMorning`, `.GodotAppLauncherNight`), each with its own
  icon and the same `MAIN`/`LAUNCHER` intent filter, and both shipping
  `android:enabled="false"`. The default is Godot's own launcher alias,
  `.GodotAppLauncher`, which keeps `@mipmap/icon` exactly as the export presets
  build it, so the icon a player has today is the icon the default still shows.
- **Exactly one is enabled, and the default is the fallback.**
  `core/launcher_icon.gd` resolves the theme to a variant and calls one Java
  method (`com.godot.game.BlackSite13LauncherIcon.apply`). That method enables
  the wanted alias first and disables the others after, so a launcher reading
  the package between the two calls never finds nothing enabled; it skips a
  component that is already in the wanted state, because every change is what
  can move the icon; and it answers `false` instead of throwing when the
  platform refuses. An unknown mode, a build without the class, and a refused
  call all leave the default icon.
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

- **It has not run on a phone.** The alias switch compiles into the app and
  the GDScript falls back cleanly, but which launchers keep the icon in place
  and which drop it can only be answered on a real device. The test is: pick
  Morning, then Night, then Gold, and look at the home screen after each.
- **It is not per accent.** Morning's yellow and Night's red give the same
  icon as that mode's green. Nine variants would be the alternative.
- **A themed-icon launcher shows the silhouette, not the colour.** On Android
  13+ with themed icons on, every variant looks the same, because the system
  draws the monochrome layer. That is the platform's rule, not a defect.
- **The store icon stays gold.** `docs/release/art/icon-512.png` and the
  feature graphic are the listing's art and do not follow a player's setting.
