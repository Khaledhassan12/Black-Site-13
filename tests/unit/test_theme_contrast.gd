extends GutTest
## The colour engine's floors (docs/decisions/0007-colour-engine.md): every
## theme clears WCAG AA for a label, text on an accent fill clears it too, and
## the team colours stay readable and apart on every theme's panel.
##
## A theme that fails here is not shippable: the settings screen offers it, so
## the player can end up on it whatever the panel does.

const TEAM_SEPARATION := 0.06  ## OKLab distance: ~3× a just-noticeable difference


func test_every_label_role_clears_the_body_text_floor() -> void:
	for palette: Palette in _palettes():
		for role: String in Palette.TEXT_ROLES:
			var ratio := palette.contrast(role, "panel")
			assert_gte(ratio, Palette.TEXT_FLOOR, "%s: %s on panel reads %.2f:1" % [_name(palette), role, ratio])


## The screen is not one surface. A label sits on a card (panel_light) and on
## fields (deep) as often as it sits on the panel, and 1.0.3 shipped a light
## theme that only ever proved the panel case. Every surface the UI draws is
## checked here.
func test_every_label_role_reads_on_every_surface() -> void:
	for palette: Palette in _palettes():
		for surface: String in ["panel", "panel_light", "deep"]:
			for role: String in Palette.TEXT_ROLES:
				var ratio := palette.contrast(role, surface)
				assert_gte(ratio, Palette.TEXT_FLOOR,
						"%s: %s on %s reads %.2f:1" % [_name(palette), role, surface, ratio])


## A menu dims the scene. In a light theme the dim was the theme's own base
## colour, which is white, so every menu became a white wash and the labels
## underneath vanished. The scrim has to end up darker than the page.
func test_the_menu_scrim_darkens_the_page() -> void:
	for palette: Palette in _palettes():
		var dimmed := Tonal.lightness(Tonal.over(palette.scrim, palette.bg))
		var page := Tonal.lightness(palette.flattened("bg"))
		assert_lt(dimmed, 0.45, "%s: the scrim leaves a dark page (%.2f over %.2f)"
				% [_name(palette), dimmed, page])


## A card has to be visible on the page and the page has to be visible under
## it: equal tones are how "white on white" ships.
func test_the_surface_ladder_separates() -> void:
	for palette: Palette in _palettes():
		var bg := Tonal.lightness(palette.flattened("bg"))
		var panel := Tonal.lightness(palette.flattened("panel"))
		var card := Tonal.lightness(palette.flattened("panel_light"))
		assert_gte(absf(panel - bg), 0.015, "%s: panel is %.3f from the page" % [_name(palette), absf(panel - bg)])
		assert_gte(absf(card - panel), 0.012, "%s: a card is %.3f from the panel" % [_name(palette), absf(card - panel)])


## The check that would have caught 1.0.3: measure the colours the Theme
## actually hands to a Label, on the surfaces the screens draw them on, rather
## than the roles in isolation.
func test_the_built_theme_hands_out_readable_label_colours() -> void:
	var restore := UiStyle.palette
	for palette: Palette in _palettes():
		UiStyle.set_palette(palette)
		var theme := UiStyle.build()
		for surface: String in ["panel", "panel_light", "deep"]:
			var bg: Color = palette.flattened(surface)
			for variation: String in ["Label", "DimLabel", "HeaderLabel", "TitleLabel"]:
				var ink: Color = theme.get_color("font_color", variation)
				var ratio := Tonal.contrast(ink, bg)
				assert_gte(ratio, Palette.TEXT_FLOOR, "%s: %s on %s reads %.2f:1"
						% [_name(palette), variation, surface, ratio])
		var on_fill: Color = theme.get_color("font_color", "PrimaryButton")
		var fill_ratio := Tonal.contrast(on_fill, palette.accent)
		assert_gte(fill_ratio, Palette.TEXT_FLOOR, "%s: PrimaryButton label on the accent fill reads %.2f:1"
				% [_name(palette), fill_ratio])
	UiStyle.set_palette(restore)


func test_text_on_an_accent_fill_clears_the_body_text_floor() -> void:
	for palette: Palette in _palettes():
		var ratio := Tonal.contrast(palette.on_accent, palette.accent)
		assert_gte(ratio, Palette.TEXT_FLOOR, "%s: on_accent on accent reads %.2f:1" % [_name(palette), ratio])


func test_every_theme_has_an_accent_and_a_mode() -> void:
	for mode: String in ThemeCatalogue.MODES:
		if mode == ThemeCatalogue.SYSTEM:
			continue
		assert_false(ThemeCatalogue.accents(mode).is_empty(), "%s offers an accent" % mode)
		assert_false(ThemeCatalogue.palette(mode, "no-such-accent").accent_id.is_empty(),
				"%s falls back to its first accent for an unknown one" % mode)


func test_team_colours_are_readable_and_stay_apart() -> void:
	for palette: Palette in _palettes():
		var plate := palette.flattened("team_plate")
		for i in GameMode.TEAM_PALETTE.size():
			var ratio := Tonal.contrast(GameMode.TEAM_PALETTE[i], plate)
			assert_gte(ratio, Palette.SHAPE_FLOOR,
					"%s: team %d reads %.2f:1 on the team plate" % [_name(palette), i, ratio])
	# The set itself, once: it is the same eight colours in every theme, so a
	# pair that is too close is too close everywhere.
	for i in GameMode.TEAM_PALETTE.size():
		for j in range(i + 1, GameMode.TEAM_PALETTE.size()):
			var apart := Tonal.distance(GameMode.TEAM_PALETTE[i], GameMode.TEAM_PALETTE[j])
			assert_gte(apart, TEAM_SEPARATION, "teams %d and %d are %.3f apart" % [i, j, apart])


## The engine's splash paints before any theme is resolved, so it carries the
## brand's base colour in project.godot. A stale value there is a navy flash on
## every launch before the gold splash appears.
func test_the_boot_background_is_the_brand_base() -> void:
	var gold := ThemeCatalogue.palette(ThemeCatalogue.DEFAULT_MODE,
			ThemeCatalogue.default_accent(ThemeCatalogue.DEFAULT_MODE))
	var boot: Color = ProjectSettings.get_setting("application/boot_splash/bg_color")
	# project.godot stores six decimals, so compare in 8-bit channels.
	assert_eq(boot.to_html(false), gold.bg.to_html(false),
			"project.godot's boot splash background is the brand base")


## Every theme the player can pick, Follow System on a handful of wallpapers
## in both variants (the platform's own ramps, not a mock), and - because 1.0.3
## shipped an unreadable screen - Follow System on ramps that are malformed the
## ways a real device can hand them over: flat, inverted, missing the neutral
## group, and a neutral ramp that is a colour rather than a grey.
func _palettes() -> Array[Palette]:
	var out := ThemeCatalogue.all_palettes()
	for seed: Color in [Color("7c4dff"), Color("ff7043"), Color("00897b"), Color("f6c445"), Color("9aa4b0")]:
		for dark: bool in [false, true]:
			out.append(ThemeCatalogue.system_palette({"source": "accent", "dark": dark,
					"tones": SystemColors.ramps(seed)}))
	for report: Dictionary in _android_reports():
		out.append(ThemeCatalogue.system_palette(report))
	for report: Dictionary in _device_shapes():
		out.append(ThemeCatalogue.system_palette(report))
	for report: Dictionary in _hostile_reports():
		out.append(ThemeCatalogue.system_palette(report))
	return out


## The set the phone actually publishes. Android's `system_neutral1_*` and
## `system_accent1_*` resources run 0, 10, 50, 100, 200 … 1000, ten times the
## scale the roles are written in. 1.0.3 read them as if they were 0..100 and
## every Follow System role collapsed onto one dark tone on his phone, which is
## the flat wash in his screenshots. These reports are the fixture that makes
## that failure a test failure.
const ANDROID_TONES := [0, 10, 50, 100, 200, 300, 400, 500, 600, 700, 800, 900, 1000]


func _android_reports() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for dark: bool in [false, true]:
		var tones := {}
		for tone: int in ANDROID_TONES:
			var l := tone / 1000.0
			tones["neutral1_%d" % tone] = Tonal.oklch(l, 0.004, 260.0)
			tones["neutral2_%d" % tone] = Tonal.oklch(l, 0.006, 260.0)
			tones["accent1_%d" % tone] = Tonal.oklch(l, 0.13, 85.0)
			tones["accent2_%d" % tone] = Tonal.oklch(l, 0.07, 200.0)
			tones["accent3_%d" % tone] = Tonal.oklch(l, 0.07, 320.0)
		out.append({"source": "wallpaper", "dark": dark, "tones": tones})
	return out


## A light surface asked for at Material tone 96 must come back near white, and
## body text at tone 10 near black, on the phone's own ramp. This is the check
## 1.0.3 would have failed on his device.
func test_the_device_ramp_is_read_in_its_own_scale() -> void:
	var tones: Dictionary = _android_reports()[0]["tones"]
	var surface := ThemeCatalogue.tone_of(tones, "neutral1", 96.0)
	var ink := ThemeCatalogue.tone_of(tones, "neutral1", 10.0)
	assert_gt(surface.get_luminance(), 0.7,
			"a light surface at tone 96 must be near white, got %s" % surface)
	assert_lt(ink.get_luminance(), 0.2,
			"body text at tone 10 must be near black, got %s" % ink)
	var dark_surface := ThemeCatalogue.tone_of(tones, "neutral1", 12.0)
	var dark_ink := ThemeCatalogue.tone_of(tones, "neutral1", 92.0)
	assert_lt(dark_surface.get_luminance(), 0.2,
			"a dark surface at tone 12 must be near black, got %s" % dark_surface)
	assert_gt(dark_ink.get_luminance(), 0.7,
			"text on a dark surface at tone 92 must be near white, got %s" % dark_ink)


## Reports a device can produce that our own ramps() never does.
func _hostile_reports() -> Array[Dictionary]:
	var flat := {}
	var white := {}
	var inverted := {}
	var no_neutral := {}
	var coloured_neutral := {}
	for tone: int in SystemColors.RAMPS:
		var l := tone / 100.0
		flat["neutral1_%d" % tone] = Color(0.62, 0.62, 0.62)
		flat["accent1_%d" % tone] = Color(0.62, 0.62, 0.62)
		white["neutral1_%d" % tone] = Color.WHITE
		white["accent1_%d" % tone] = Color.WHITE
		inverted["neutral1_%d" % tone] = Tonal.oklch(1.0 - l, 0.0, 0.0)
		inverted["accent1_%d" % tone] = Tonal.oklch(1.0 - l, 0.12, 260.0)
		no_neutral["accent1_%d" % tone] = Tonal.oklch(l, 0.12, 260.0)
		no_neutral["accent2_%d" % tone] = Tonal.oklch(l, 0.06, 200.0)
		coloured_neutral["neutral1_%d" % tone] = Tonal.oklch(l, 0.10, 90.0)
		coloured_neutral["accent1_%d" % tone] = Tonal.oklch(l, 0.10, 90.0)
	return [
		{"source": "wallpaper", "dark": false, "tones": flat},
		{"source": "wallpaper", "dark": false, "tones": white},
		{"source": "wallpaper", "dark": true, "tones": white},
		{"source": "wallpaper", "dark": false, "tones": inverted},
		{"source": "wallpaper", "dark": false, "tones": no_neutral},
		{"source": "wallpaper", "dark": true, "tones": no_neutral},
		{"source": "wallpaper", "dark": false, "tones": coloured_neutral},
	]


## Every shape a vendor's report can take, not only the one his phone does:
## a ramp with nothing but black and white, a partial ramp, a vendor that
## publishes Material's own 0..100 scale, a device with no neutral group at all,
## a device with a single tone per group, and a report whose keys are not
## numbers. Each one has to end in a readable theme and a log line.
func _device_shapes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for dark: bool in [false, true]:
		out.append({"source": "wallpaper", "dark": dark, "tones": {
				"neutral1_0": Color.BLACK, "neutral1_1000": Color.WHITE,
				"accent1_0": Color.BLACK, "accent1_1000": Color.WHITE}})
		var partial := {}
		for tone: int in [0, 500, 1000]:
			partial["neutral1_%d" % tone] = Tonal.oklch(tone / 1000.0, 0.004, 260.0)
			partial["accent1_%d" % tone] = Tonal.oklch(tone / 1000.0, 0.13, 85.0)
		out.append({"source": "wallpaper", "dark": dark, "tones": partial})
		var native_scale := {}
		for tone: int in [0, 10, 20, 30, 40, 50, 60, 70, 80, 90, 100]:
			native_scale["neutral1_%d" % tone] = Tonal.oklch(tone / 100.0, 0.004, 260.0)
			native_scale["accent1_%d" % tone] = Tonal.oklch(tone / 100.0, 0.13, 85.0)
		out.append({"source": "wallpaper", "dark": dark, "tones": native_scale})
		var accent_only := {}
		for tone: int in ANDROID_TONES:
			accent_only["accent1_%d" % tone] = Tonal.oklch(tone / 1000.0, 0.13, 85.0)
		out.append({"source": "wallpaper", "dark": dark, "tones": accent_only})
		out.append({"source": "wallpaper", "dark": dark, "tones": {
				"neutral1_500": Tonal.oklch(0.5, 0.004, 260.0),
				"accent1_500": Tonal.oklch(0.5, 0.13, 85.0)}})
		out.append({"source": "wallpaper", "dark": dark, "tones": {
				"neutral1_light": Color.WHITE, "neutral1_dark": Color.BLACK,
				"accent1_40": Tonal.oklch(0.4, 0.13, 85.0),
				"accent1_80": Tonal.oklch(0.8, 0.13, 85.0)}})
	return out


## A key that is not a number is not tone 0. Read as 0 it would drag every
## surface to black on a device that names its tones instead of numbering them.
func test_a_named_tone_key_is_not_read_as_black() -> void:
	var tones := {"neutral1_light": Color.WHITE, "neutral1_dark": Color.BLACK,
			"accent1_40": Tonal.oklch(0.4, 0.13, 85.0), "accent1_80": Tonal.oklch(0.8, 0.13, 85.0)}
	var surface := ThemeCatalogue.tone_of(tones, "neutral1", 96.0)
	assert_gt(surface.get_luminance(), 0.05,
			"a named key must not become tone 0; got %s" % surface)


## One tone per group is a whole device in some vendor skins: the theme has to
## come out readable, with its surfaces still apart.
func test_a_single_tone_per_group_still_reads() -> void:
	var p := ThemeCatalogue.system_palette({"source": "wallpaper", "dark": false, "tones": {
			"neutral1_500": Tonal.oklch(0.5, 0.004, 260.0),
			"accent1_500": Tonal.oklch(0.5, 0.13, 85.0)}})
	for role: String in Palette.TEXT_ROLES:
		for surface: String in ["panel", "panel_light", "deep"]:
			assert_gte(p.contrast(role, surface), Palette.TEXT_FLOOR,
					"single tone: %s on %s reads %.2f:1" % [role, surface, p.contrast(role, surface)])


static func _name(palette: Palette) -> String:
	return palette.id if palette.accent_id.is_empty() else "%s/%s" % [palette.id, palette.accent_id]
