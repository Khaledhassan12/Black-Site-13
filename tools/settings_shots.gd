extends Node
## Dev tool: renders the Appearance tab in every theme, one PNG each, for the
## release notes and for review.
##   xvfb-run -a godot --path . res://tools/settings_shots.tscn -- --out /tmp/blacksite13-shots
##
## It drives the real settings screen and the real colour engine, so what the
## images show is what a player gets: the pick applies immediately, and the
## preview card under the chips is the live theme.

const DEFAULT_OUT := "user://theme-shots"


func _ready() -> void:
	var out := Platform.get_user_arg("--out")
	if out.is_empty():
		out = DEFAULT_OUT
	DirAccess.make_dir_recursive_absolute(out)
	# Behind the screen, as the menu backdrop would be; it follows the theme so
	# the images show the theme's own base colour rather than the old one.
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.color = UiStyle.palette.bg
	ColorEngine.changed.connect(func(palette: Palette) -> void: backdrop.color = palette.bg)
	add_child(backdrop)
	var menu := SettingsMenu.new()
	add_child(menu)
	menu.open()
	menu.show_appearance()
	for mode: String in ThemeCatalogue.MODES:
		var picks := ThemeCatalogue.accents(mode)
		if picks.is_empty():
			picks = [""]
		for pick: String in picks:
			ColorEngine.set_theme(mode, pick)
			await get_tree().process_frame
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var name := mode if pick.is_empty() else "%s-%s" % [mode, pick]
			var image := get_viewport().get_texture().get_image()
			image.save_png("%s/%s.png" % [out, name])
			print("saved ", out, "/", name, ".png")
	get_tree().quit()
