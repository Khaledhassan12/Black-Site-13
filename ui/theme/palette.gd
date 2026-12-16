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
	var surface := flattened("panel")
	if Tonal.contrast(color, surface) >= floor:
		return color
	var away := 1.0 if Tonal.lightness(surface) < 0.5 else -1.0
	var l := Tonal.lightness(color)
	for _i in 20:
		l = clampf(l + away * 0.03, 0.0, 1.0)
		var probe := Tonal.tone(color, l)
		if Tonal.contrast(probe, surface) >= floor:
			return probe
	return Color.WHITE if away > 0.0 else Color.BLACK
