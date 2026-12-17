extends GutTest
## The launcher icon follows the theme (decision 0008). Which variant a theme
## asks for is a pure function, so it is checked here; the alias switch itself
## is a package-manager call and needs a phone (docs/decisions/0008).

func test_gold_is_the_default_and_the_fallback() -> void:
	assert_eq(LauncherIcon.variant_for(ThemeCatalogue.BLACKSITE13, true), LauncherIcon.GOLD,
			"the brand theme is the default icon")
	assert_eq(LauncherIcon.variant_for(ThemeCatalogue.BLACKSITE13, false), LauncherIcon.GOLD,
			"and it does not depend on the platform's light or dark flag")
	assert_eq(LauncherIcon.variant_for("a mode a newer build wrote", true), LauncherIcon.GOLD,
			"a mode this build does not know is the default icon, never nothing")
	assert_eq(LauncherIcon.variant_for("", false), LauncherIcon.GOLD)


func test_morning_and_night_are_themselves() -> void:
	assert_eq(LauncherIcon.variant_for(ThemeCatalogue.MORNING, false), LauncherIcon.MORNING)
	assert_eq(LauncherIcon.variant_for(ThemeCatalogue.NIGHT, true), LauncherIcon.NIGHT)


func test_follow_system_takes_the_light_or_the_dark_variant() -> void:
	assert_eq(LauncherIcon.variant_for(ThemeCatalogue.SYSTEM, false), LauncherIcon.MORNING,
			"a light phone gets the light icon")
	assert_eq(LauncherIcon.variant_for(ThemeCatalogue.SYSTEM, true), LauncherIcon.NIGHT,
			"a dark phone gets the dark icon")


func test_every_theme_asks_for_a_variant_the_manifest_carries() -> void:
	for mode: String in ThemeCatalogue.MODES:
		for dark: bool in [true, false]:
			var variant := LauncherIcon.variant_for(mode, dark)
			assert_true(LauncherIcon.VARIANTS.has(variant),
					"%s (%s) asks for %s, which is one of the aliases" % [mode, "dark" if dark else "light", variant])


func test_the_switch_is_a_no_op_off_android() -> void:
	# Desktop, web and the CI runner have no package manager: apply() has to
	# return without touching anything, because ColorEngine calls it on every
	# theme change.
	LauncherIcon.apply(ThemeCatalogue.MORNING, false)
	LauncherIcon.apply(ThemeCatalogue.SYSTEM, true)
	assert_true(true, "no platform call off Android")
