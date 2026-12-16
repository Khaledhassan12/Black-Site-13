class_name Palette
extends RefCounted
## One theme's colours, as roles rather than raw values. `UiStyle` builds the
## project Theme from a Palette and every screen asks for a role, so a theme
## is a set of values in this shape and no widget keeps a colour of its own.
##
## The floors every theme has to clear (tests/unit/test_theme_contrast.gd
## asserts them; docs/decisions/0007-colour-engine.md carries the table):
## every role in TEXT_ROLES reads at 4.5:1 or better on `panel`, `on_accent`
## at 4.5:1 or better on `accent`, and the team colours at 3:1 on `panel`
## without any two of them collapsing into each other.

## Roles that carry a label, so WCAG AA for body text: 4.5:1 on `panel`.
const TEXT_ROLES := ["text", "text_dim", "accent_ink", "secondary", "warn", "danger", "good",
		"shield", "health"]
const TEXT_FLOOR := 4.5
## Floor for a shape, a bar or a swatch: graphics need 3:1, not 4.5:1.
const SHAPE_FLOOR := 3.0

var id := ""  ## "blacksite13", "morning", "night" or "system"
var accent_id := ""  ## "gold", "green", …; "" for Follow System
var dark := true
## Follow System only: where the colours came from ("wallpaper", "accent",
## "none"), so the settings screen can say it in the player's words.
var source := ""

# Surfaces, from the sunken one to the raised one
var bg := Color.BLACK  ## behind everything: the window's own clear colour
var deep := Color.BLACK  ## a sunken surface: plates, fields, disabled
var panel := Color(0.0, 0.0, 0.0, 0.9)  ## cards and panels
var panel_light := Color(0.0, 0.0, 0.0, 0.92)  ## a raised card
var overlay := Color(0.0, 0.0, 0.0, 0.45)  ## the dim a menu puts over the world
## The veil a menu lays over the scene. Always darker than the theme: in a light
## theme `bg` is white, and dimming with it turned every menu into a white wash
## (1.0.3, found on a phone in Follow System on a light wallpaper).
var scrim := Color(0.0, 0.0, 0.0, 0.45)
# Lines and accents
var line := Color(1.0, 1.0, 1.0, 0.22)
var accent := Color.WHITE  ## fills, borders, glows
var accent_deep := Color.WHITE  ## the pressed step of it
var accent_ink := Color.WHITE  ## the accent as text on `panel`
var on_accent := Color.BLACK  ## text and glyphs on an `accent` fill
var secondary := Color.WHITE  ## the accent's neighbour: a step, not a second accent
# Text
var text := Color.WHITE
var text_dim := Color.WHITE
var highlight := Color.WHITE  ## a sheen, a crosshair
var shadow := Color(0.0, 0.0, 0.0, 0.62)  ## outlines over the world, any theme
# Status
var warn := Color.ORANGE
var danger := Color.RED
var good := Color.GREEN
var shield := Color.WHITE
var health := Color.WHITE
## The backdrop's runner tints and glows (MenuBackdrop, LoadingCover).
var glow: Array[Color] = []
## The plate anything team-coloured sits on. Team colours keep their own
## values in every theme (a team has to look like itself wherever it plays),
## and this dark plate is what they are measured against, not the panel.
var team_plate := Color(0.07, 0.06, 0.04)



func copy() -> Palette:
	var out := Palette.new()
	for prop: Dictionary in out.get_property_list():
		if int(prop.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var value: Variant = get(prop.name)
			out.set(prop.name, (value as Array).duplicate() if value is Array else value)
	return out


## `role` with its alpha laid over `bg`: the colour the player actually sees
## for a panel or a plate, which is what a contrast ratio has to measure.
func flattened(role: String) -> Color:
	return Tonal.over(get(role), bg)


## WCAG contrast between two roles, each composited over `bg`.
func contrast(a: String, b: String) -> float:
	return Tonal.contrast(flattened(a), flattened(b))


## `color` made readable on this theme's panel: its lightness moves away from
## the panel (hue and chroma kept) until it clears `floor`. Team colours go
## through this, so a team keeps its identity in every theme; the 3D world
## keeps the raw colour, where the lighting is the theme.
func legible(color: Color, floor := TEXT_FLOOR) -> Color:
	return readable_on(color, flattened("panel"), floor)


## `color` made readable on `surface` (an already-composited colour): its
## lightness moves away from the surface, hue and chroma kept, until it clears
## `floor`. This is what makes a palette safe whatever ramp it was built from.
static func readable_on(color: Color, surface: Color, floor := TEXT_FLOOR) -> Color:
	if Tonal.contrast(color, surface) >= floor:
		return color
	var away := 1.0 if Tonal.lightness(surface) < 0.5 else -1.0
	var l := Tonal.lightness(color)
	for _i in 24:
		l = clampf(l + away * 0.04, 0.0, 1.0)
		var probe := Tonal.tone(color, l)
		if Tonal.contrast(probe, surface) >= floor:
			return probe
	return Color.WHITE if away > 0.0 else Color.BLACK


## Makes the palette safe to draw on, whatever it was built from. The floors
## are the ones tests/unit/test_theme_contrast.gd asserts, applied here rather
## than trusted: a platform ramp with an odd shape used to pass the test (which
## only ever fed it ramps of our own making) and still ship an unreadable
## screen. Every label is stepped until it reads on each surface a screen
## actually uses, text on an accent fill reads too, and the menu scrim is
## forced dark so a light theme dims the scene instead of whitening it.
func repair() -> void:
	# Surfaces first: the text floors are measured against them, so moving a
	# surface after the labels are fixed would undo the fix. The first run of
	# the new test failed on exactly that (4.19:1 against a panel that had
	# moved one step after the label was stepped).
	_separate_surfaces()
	# Measured here, on the surfaces repair is about to use, not on the ones the
	# ramp produced: the ladder pass above moves them, and a spread ramp can pass
	# a check taken before it and then have no ink that reads on all three.
	if not _one_ink_covers_all():
		_rescue_surfaces()
		_separate_surfaces()
	var surfaces: Array[Color] = [flattened("panel"), flattened("panel_light"), flattened("deep")]
	for role: String in TEXT_ROLES:
		set(role, _readable_on_all(get(role), surfaces))
	on_accent = _readable_on_all(on_accent, [accent] as Array[Color])
	if Tonal.lightness(Tonal.over(scrim, bg)) > 0.4:
		scrim = Color(Tonal.oklch(0.10, Tonal.chroma(accent) * 0.4, Tonal.hue(accent)), 0.72)
	if Tonal.lightness(Tonal.over(scrim, bg)) > 0.4:
		scrim = Color(0.0, 0.0, 0.0, 0.72)


## Pushes the surfaces apart until a card reads on the page and the page reads
## under the card. A flat ramp hands back one tone for every surface, which is
## how "white cards on a white page" ships; the ladder is a guarantee here, not
## something the ramp is trusted to provide.
func _separate_surfaces() -> void:
	var bg_l := Tonal.lightness(flattened("bg"))
	var away := -1.0 if bg_l > 0.5 else 1.0
	for step: Array in [["panel", "bg", 0.025], ["panel_light", "panel", 0.015], ["deep", "bg", 0.06]]:
		var role: String = step[0]
		var anchor: String = step[1]
		var want: float = step[2]
		for _i in 14:
			var anchor_l := Tonal.lightness(flattened(anchor))
			if absf(Tonal.lightness(flattened(role)) - anchor_l) >= want:
				break
			var raw: Color = get(role)
			set(role, Color(Tonal.tone(raw, clampf(Tonal.lightness(raw) + away * 0.02, 0.0, 1.0)), raw.a))


## One ink that reads on every surface, chosen together rather than one surface
## at a time. Stepping a role against each surface in turn lets the three steps
## undo each other: on a device whose card sits on the other side of the page
## from the panel, the ink that clears one fails the next, and the role ends up
## worse than it started (measured: 3.5:1 -> 4.08:1 -> 3.87:1 across three
## attempts at a sequential fix). Here every candidate lightness is scored
## against all three surfaces at once and the best one wins, so the result can
## never be worse than the best any single lightness could do.
static func _readable_on_all(color: Color, surfaces: Array[Color]) -> Color:
	# Candidates in order of distance from the colour we were given, so the ink
	# stays as close to the palette's own as it can: taking the first lightness
	# that clears from black upward turned a dark theme's near-white text into a
	# mid grey that reads but looks nothing like the theme.
	var l0 := Tonal.lightness(color)
	var candidates: Array[float] = []
	for i in 41:
		candidates.append(i / 40.0)
	candidates.sort_custom(func(a: float, b: float) -> bool: return absf(a - l0) < absf(b - l0))
	var best := color
	var best_worst := -1.0
	for l: float in candidates:
		var candidate := Tonal.tone(color, l)
		var worst := 99.0
		for surface: Color in surfaces:
			worst = minf(worst, Tonal.contrast(candidate, surface))
		if worst >= TEXT_FLOOR:
			return candidate
		if worst > best_worst:
			best_worst = worst
			best = candidate
	return best


## Is there any lightness at all that reads on the three surfaces at once?
func _one_ink_covers_all() -> bool:
	var surfaces: Array[Color] = [flattened("panel"), flattened("panel_light"), flattened("deep")]
	for i in 41:
		var candidate := Tonal.tone(accent, i / 40.0)
		var worst := 99.0
		for surface: Color in surfaces:
			worst = minf(worst, Tonal.contrast(candidate, surface))
		if worst >= TEXT_FLOOR:
			return true
	return false


## A ramp that cannot give three surfaces one shared ink - a device publishing a
## single tone per group, or one whose card and page sit on opposite sides - gets
## its surfaces from the theme's own end instead: three explicit steps, all on
## the side the theme already lives at, so one ink covers them and the card still
## reads against its page.
func _rescue_surfaces() -> void:
	var base := 0.07 if dark else 0.93
	var step := 0.04 if dark else -0.04
	panel = Color(Tonal.tone(accent, base), panel.a)
	panel_light = Color(Tonal.tone(accent, clampf(base + step, 0.0, 1.0)), panel_light.a)
	deep = Color(Tonal.tone(accent, clampf(base - step * 1.8, 0.0, 1.0)), deep.a)
	Log.w("theme", "the report cannot give three surfaces one ink; using the theme's own end")
