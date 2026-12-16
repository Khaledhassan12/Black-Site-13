class_name ThemeCatalogue
extends RefCounted
## The colour engine's catalogue: the themes the player can pick, and the rules
## that turn a base colour and an accent into a full Palette.
##
## Two kinds of theme live here.
## - Hand-made: the game's gold identity (the default), Morning
##   (light) and Night (dark). Each is a base colour plus the accents the owner
##   named; `derive` fills in every other role from that pair, so all three are
##   built by one set of rules rather than three sets of hexes. The brand's own
##   palette pins its supporting roles by hand, because it is designed.
## - Follow System: Material 3 dynamic colour. The platform's tonal palettes
##   (SystemColors) are mapped to the same roles, in the light or dark variant
##   the system reports.

const BLACKSITE13 := "blacksite13"
const SYSTEM := "system"
const MORNING := "morning"
const NIGHT := "night"
const DEFAULT_MODE := BLACKSITE13
## In the order the settings screen lists them.
const MODES := [BLACKSITE13, SYSTEM, MORNING, NIGHT]

## Base colour and named accents per mode. `roles` pins any role by hand and
## `ink` is the accent's readable step when the fill itself is too bright to
## carry a label (Morning's yellow is).
const THEMES := {
	BLACKSITE13: {"dark": true, "bg": Color("0a0805"), "accents": {
		"gold": {"accent": Color("ffc830"), "roles": {
			## The 13B gold palette as the brand drew it (commit 23f42bc): its
			## supporting roles are its own, so the identity does not move.
			"deep": Color(0.0706, 0.0627, 0.0392),
			"panel": Color(0.0980, 0.0863, 0.0510, 0.9),
			"panel_light": Color(0.1608, 0.1412, 0.0863, 0.92),
			"line": Color("ffb020", 0.22),
			"accent_deep": Color("8a6500"),
			"secondary": Color("f97415"),
			"warn": Color("ffb020"),
			"danger": Color("ff3b41"),
			"good": Color("4fd08a"),
			"text": Color("f7f3e8"),
			"text_dim": Color("a99e7e"),
			"health": Color("f7f3e8"),
			"team_plate": Color("14100a"),
		}},
	}},
	MORNING: {"dark": false, "bg": Color("ffffff"), "accents": {
		"green": {"accent": Color("1e7a45")},
		"yellow": {"accent": Color("ffc400"), "ink": Color("7a5c00")},
		"red": {"accent": Color("c62828")},
		"black": {"accent": Color("141414")},
	}},
	NIGHT: {"dark": true, "bg": Color("000000"), "accents": {
		"green": {"accent": Color("3ddc84")},
		"white": {"accent": Color("f2f5f8")},
		"yellow": {"accent": Color("ffd54f")},
		"red": {"accent": Color("ff5252")},
	}},
}


## The accents `mode` offers, in the order the settings screen lists them.
static func accents(mode: String) -> Array:
	if mode == SYSTEM or not THEMES.has(mode):
		return []
	return (THEMES[mode]["accents"] as Dictionary).keys()


static func default_accent(mode: String) -> String:
	var picks := accents(mode)
	return str(picks[0]) if not picks.is_empty() else ""


## The theme `mode` with `accent`; an accent the mode does not offer falls back
## to its first, so a settings file written by another version still opens.
static func palette(mode: String, accent: String) -> Palette:
	if not THEMES.has(mode):
		mode = DEFAULT_MODE
	var theme: Dictionary = THEMES[mode]
	var named: Dictionary = theme["accents"]
	var pick := accent if named.has(accent) else default_accent(mode)
	var spec: Dictionary = named[pick]
	var p := derive(mode, pick, theme["bg"], spec["accent"], bool(theme["dark"]))
	for role: String in spec.get("roles", {}):
		p.set(role, spec["roles"][role])
	if spec.has("ink"):
		p.accent_ink = spec["ink"]
	p.repair()
	return p


## Every theme the player can pick, for the tests and the settings preview.
static func all_palettes() -> Array[Palette]:
	var out: Array[Palette] = []
	for mode: String in MODES:
		for pick: String in accents(mode):
			out.append(palette(mode, pick))
	return out


## Follow System: the platform's tonal palettes, mapped to the game's roles.
## Material 3's own role picks are used where the game has an equivalent
## (primary from accent1, surfaces from the neutral ramp, on-colours from the
## opposite end of the same ramp). The game's status colours are tonal steps of
## fixed seeds because they are drawn as fills as well as text.
static func system_palette(report: Dictionary) -> Palette:
	var tones: Dictionary = report.get("tones", {})
	if tones.is_empty():
		var fallback := palette(DEFAULT_MODE, default_accent(DEFAULT_MODE))
		fallback.id = SYSTEM
		fallback.accent_id = ""
		fallback.source = "none"
		return fallback
	var dark: bool = bool(report.get("dark", false))
	var p := derive(SYSTEM, "", tone_of(tones, "neutral1", 0.0 if dark else 100.0),
			tone_of(tones, "accent1", 80.0 if dark else 40.0), dark)
	p.source = str(report.get("source", "accent"))
	p.deep = tone_of(tones, "neutral1", 8.0 if dark else 94.0)
	p.panel = Color(tone_of(tones, "neutral1", 12.0 if dark else 96.0), 0.9)
	p.panel_light = Color(tone_of(tones, "neutral1", 18.0 if dark else 92.0), 0.92)
	p.text = tone_of(tones, "neutral1", 92.0 if dark else 10.0)
	p.text_dim = tone_of(tones, "neutral1", 80.0 if dark else 30.0)
	p.health = p.text
	p.line = Color(tone_of(tones, "accent1", 80.0 if dark else 50.0), 0.26)
	p.accent_deep = tone_of(tones, "accent1", 68.0 if dark else 30.0)
	p.accent_ink = ink_on(p.accent, p.panel, p.bg, Palette.TEXT_FLOOR)
	p.shield = p.accent_ink
	p.on_accent = tone_of(tones, "accent1", 20.0 if dark else 100.0)
	p.secondary = tone_of(tones, "accent2", 80.0 if dark else 40.0)
	p.overlay = Color(p.bg, 0.45)
	p.scrim = Color(tone_of(tones, "neutral1", 6.0 if dark else 10.0), 0.5 if dark else 0.72)
	p.glow = [p.accent, p.secondary, p.good, p.accent_deep]
	p.repair()
	return p


## A hand-made theme: the base and the accent decide the surfaces and the
## accent's family; text and status colours step away from the base in OKLab,
## so their contrast is a property of the rules rather than of a hex someone
## tuned by eye. Neutrals keep a trace of the accent's hue, which is what stops
## a light theme reading as the gold theme with the lights on.
static func derive(id: String, accent_id: String, bg: Color, accent: Color, dark: bool) -> Palette:
	var p := Palette.new()
	p.id = id
	p.accent_id = accent_id
	p.dark = dark
	p.bg = bg
	var base_l := Tonal.lightness(bg)
	var hue := Tonal.hue(accent)
	var chroma := Tonal.chroma(accent) * 0.08
	p.deep = Tonal.oklch(base_l + (0.02 if dark else -0.055), chroma, hue)
	p.panel = Color(Tonal.oklch(base_l + (0.055 if dark else -0.035), chroma, hue), 0.9)
	p.panel_light = Color(Tonal.oklch(base_l + (0.11 if dark else -0.02), chroma, hue), 0.92)
	p.overlay = Color(bg, 0.45)
	# A hairline on white needs a neutral, not the accent at low alpha: the
	# accent at 0.22 was invisible on a light surface, so cards lost their edge.
	p.scrim = Color(Tonal.oklch(0.12 if not dark else 0.03, chroma, hue), 0.72 if not dark else 0.45)
	p.line = Color(accent, 0.22) if dark else Color(Tonal.oklch(0.55, chroma * 2.0, hue), 0.5)
	p.accent = accent
	p.accent_deep = Tonal.tone(accent, Tonal.lightness(accent) - 0.12)
	p.accent_ink = ink_on(accent, p.panel, bg, Palette.TEXT_FLOOR)
	p.on_accent = on_fill(accent)
	# The second warm is a label colour too (menu rows, lobby status), so it
	# clears the same floor on the panel as the accent's own ink step.
	p.secondary = ink_on(Tonal.oklch(Tonal.lightness(accent) - 0.06, Tonal.chroma(accent) * 1.1,
			hue + 32.0), p.panel, bg, Palette.TEXT_FLOOR)
	p.text = Tonal.oklch(0.95 if dark else 0.22, chroma, hue)
	p.text_dim = Tonal.oklch(0.70 if dark else 0.44, chroma, hue)
	p.highlight = Tonal.oklch(0.99 if dark else 0.14, chroma, hue)
	p.team_plate = Tonal.oklch(0.20, chroma * 2.0, hue)
	p.warn = Tonal.oklch(0.82 if dark else 0.52, 0.14, 70.0)
	p.danger = Tonal.oklch(0.74 if dark else 0.50, 0.17, 28.0)
	p.good = Tonal.oklch(0.82 if dark else 0.50, 0.13, 150.0)
	p.shield = p.accent_ink
	p.health = p.text
	p.glow = [accent, p.secondary, p.good, p.accent_deep]
	return p


## `accent` as text on `panel` over `bg`: itself when it already clears
## `floor`, else the same hue stepped lighter (dark theme) or darker (light).
static func ink_on(accent: Color, panel: Color, bg: Color, floor: float) -> Color:
	var surface := Tonal.over(panel, bg)
	if Tonal.contrast(accent, surface) >= floor:
		return accent
	var away := 1.0 if Tonal.lightness(surface) < 0.5 else -1.0
	var l := Tonal.lightness(accent)
	for _i in 20:
		l = clampf(l + away * 0.03, 0.0, 1.0)
		var probe := Tonal.tone(accent, l)
		if Tonal.contrast(probe, surface) >= floor:
			return probe
	return Color.WHITE if away > 0.0 else Color.BLACK


## Text on an accent fill: whichever of black and white reads better.
static func on_fill(fill: Color) -> Color:
	var white := Tonal.contrast(Color.WHITE, fill)
	var black := Tonal.contrast(Color.BLACK, fill)
	return Color.WHITE if white >= black else Color.BLACK


## Tone `tone` of `group` in a platform palette. Android publishes every tenth
## tone, so Material 3's in-between surface tones are interpolated in OKLab
## between the two the platform does give, which keeps the hue of its ramp.
## One tone of a group, in the Material 0..100 scale the roles above are written
## in.
##
## The phone does not publish that scale. Android's `system_neutral1_*`
## resources run 0, 10, 50, 100, 200 … 1000, where 500 is Material's 50 and
## 1000 is white; the ramps built on a desktop run 0..100. So the scale is read
## off the keys themselves and the request is converted, and the two tones
## blended are the ones the ramp actually has.
##
## 1.0.3 searched ±10 from the requested tone instead, so on his phone tone 96
## found the 0 and 100 keys of a 0..1000 ramp and came back 96% of the way from
## black to near-black: every role landed on one dark tone and Follow System
## collapsed. A group with no tones at all is a bug, not a colour, so it is
## reported rather than quietly greyed.
static func tone_of(tones: Dictionary, group: String, tone: float, alpha := 1.0) -> Color:
	var keys := _tones_of(tones, group)
	if keys.is_empty():
		# A device that omits a whole group is a device quirk, not a crash: fall
		# back along the same ramp family so the theme still follows something,
		# and say so once in the log. Going grey here is what 1.0.3 did.
		for other: String in ["neutral2", "accent1", "accent2"]:
			if other == group:
				continue
			keys = _tones_of(tones, other)
			if not keys.is_empty():
				Log.w("theme", "the system report has no %s tones; using %s" % [group, other])
				group = other
				break
	if keys.is_empty():
		Log.e("theme", "the system report has no tones at all; Follow System cannot follow it")
		return Color.MAGENTA if OS.is_debug_build() else Color.GRAY
	# The scale is read off the tones this group actually published, so a phone
	# at 0..1000, a vendor at 0..100, and a report with three keys all work.
	var scale := 10.0 if float(keys[keys.size() - 1][0]) > 100.0 else 1.0
	var want := tone * scale
	var lo: Array = keys[0]
	var hi: Array = keys[keys.size() - 1]
	for pair: Array in keys:
		if float(pair[0]) <= want:
			lo = pair
		if float(pair[0]) >= want:
			hi = pair
			break
	# A single tone for the group, or a request beyond both ends: hold that tone
	# rather than extrapolating past it.
	var span := float(hi[0]) - float(lo[0])
	if span <= 0.0:
		return Color(tones[lo[1]], alpha)
	var t := clampf((want - float(lo[0])) / span, 0.0, 1.0)
	return Color(Tonal.blend(tones[lo[1]], tones[hi[1]], t), alpha)


## The tones a group published, as [tone, key] pairs, ascending. Only a suffix
## that is a whole number counts: a report that adds `neutral1_light` must not
## be read as tone 0 and drag every surface to black.
static func _tones_of(tones: Dictionary, group: String) -> Array:
	var out: Array = []
	var prefix := group + "_"
	for key: String in tones:
		if not key.begins_with(prefix):
			continue
		var suffix := key.substr(prefix.length())
		if not suffix.is_valid_int():
			continue
		out.append([float(suffix.to_int()), key])
	out.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	return out
