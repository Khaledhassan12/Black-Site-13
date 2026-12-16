extends SceneTree
## Dev tool: prints the contrast table every theme has to clear, and the team
## colours on each theme's panel. This is the table in
## docs/decisions/0007-colour-engine.md.
##   godot --headless --path . -s tools/theme_table.gd

## GameMode.TEAM_PALETTE, in the order a host picks it.
const TEAMS := [["gold", Color("ffc830")], ["burn", Color("f97415")], ["red", Color("ff3b41")],
		["green", Color("a8d86b")], ["teal", Color("7fd1c0")], ["pink", Color("e86fb0")],
		["sand", Color("e8c7a0")], ["white", Color("f7f3e8")]]


func _initialize() -> void:
	var palettes := ThemeCatalogue.all_palettes()
	# A few Follow System samples: four wallpaper seeds, light and dark.
	for seed: Color in [Color("7c4dff"), Color("ff7043"), Color("00897b"), Color("f6c445")]:
		for dark: bool in [false, true]:
			palettes.append(ThemeCatalogue.system_palette({"source": "accent", "dark": dark,
					"tones": SystemColors.ramps(seed)}))
	print("| theme | text | dim | accent label | on accent | warn | danger | good | health |")
	print("| --- | --- | --- | --- | --- | --- | --- | --- | --- |")
	for p: Palette in palettes:
		print("| %s | %.2f | %.2f | %.2f | %.2f | %.2f | %.2f | %.2f | %.2f |" % [
				_name(p), p.contrast("text", "panel"), p.contrast("text_dim", "panel"),
				p.contrast("accent_ink", "panel"), Tonal.contrast(p.on_accent, p.accent),
				p.contrast("warn", "panel"), p.contrast("danger", "panel"),
				p.contrast("good", "panel"), p.contrast("health", "panel")])
	print("")
	print("| theme | team colours on the team plate (min / worst team) | pairs closer than 0.06 |")
	print("| --- | --- | --- |")
	for p: Palette in palettes:
		var worst := ""
		var low := 99.0
		var drawn: Array[Color] = []
		for team: Array in TEAMS:
			drawn.append(team[1])
		for k in TEAMS.size():
			var team: Array = TEAMS[k]
			var r := Tonal.contrast(drawn[k], p.flattened("team_plate"))
			if r < low:
				low = r
				worst = str(team[0])
		var close := []
		for i in TEAMS.size():
			for j in range(i + 1, TEAMS.size()):
				var a: Color = drawn[i]
				var b: Color = drawn[j]
				if Tonal.distance(a, b) < 0.06:
					close.append("%s/%s" % [TEAMS[i][0], TEAMS[j][0]])
		print("| %s | %.2f (%s) | %s |" % [_name(p), low, worst, ", ".join(close) if not close.is_empty() else "none"])
	quit()


static func _name(p: Palette) -> String:
	var label := p.id if p.accent_id.is_empty() else "%s/%s" % [p.id, p.accent_id]
	return label + (" light" if not p.dark else " dark")
