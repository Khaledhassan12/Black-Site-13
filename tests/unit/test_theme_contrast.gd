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


## Every theme the player can pick, plus Follow System on a handful of
## wallpapers in both variants (the platform's own ramps, not a mock).
func _palettes() -> Array[Palette]:
	var out := ThemeCatalogue.all_palettes()
	for seed: Color in [Color("7c4dff"), Color("ff7043"), Color("00897b"), Color("f6c445"), Color("9aa4b0")]:
		for dark: bool in [false, true]:
			out.append(ThemeCatalogue.system_palette({"source": "accent", "dark": dark,
					"tones": SystemColors.ramps(seed)}))
	return out


static func _name(palette: Palette) -> String:
	return palette.id if palette.accent_id.is_empty() else "%s/%s" % [palette.id, palette.accent_id]
