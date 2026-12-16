extends GutTest
## A theme change has to reach the screen that is already open. A Control that
## resolved its theme items does not re-resolve them when the window's theme is
## replaced, and a CanvasLayer never inherits the window's theme at all, so
## UiStyle.bind() makes a screen root own the theme for its subtree. This is
## the check that keeps that true: without the bind, both assertions fail.

func test_an_open_screen_re_resolves_every_control_after_a_switch() -> void:
	var screen := SettingsMenu.new()
	add_child_autofree(screen)
	screen.open()
	var label := Label.new()
	label.text = "probe"
	screen.add_child(label)
	var button := Button.new()
	screen.add_child(button)
	await get_tree().process_frame

	var label_before := label.get_theme_color("font_color")
	var button_before := (button.get_theme_stylebox("normal") as StyleBoxFlat).bg_color
	assert_eq(label_before, UiStyle.palette.text, "the open screen starts on the live palette")

	ColorEngine.set_theme(ThemeCatalogue.MORNING, ThemeCatalogue.default_accent(ThemeCatalogue.MORNING))
	await get_tree().process_frame

	assert_ne(label.get_theme_color("font_color"), label_before,
			"a label already on screen takes the new theme's text colour")
	assert_ne((button.get_theme_stylebox("normal") as StyleBoxFlat).bg_color, button_before,
			"a button already on screen takes the new theme's plate")
	assert_eq(label.get_theme_color("font_color"), UiStyle.palette.text,
			"and it is the new palette's text colour, not the default theme's")

	ColorEngine.set_theme(ThemeCatalogue.DEFAULT_MODE, "gold")
	await get_tree().process_frame
	assert_eq(label.get_theme_color("font_color"), UiStyle.palette.text, "and back again")
