class_name SettingsMenu
extends PanelContainer
## Settings screen (PLAN §3.13, §3.16): controls, video, audio, accessibility
## and key remapping. Built from SCHEMA; changes apply immediately (through
## Events.settings_changed) and are saved when the screen closes.

signal closed

## [section, key, label key, kind, min, max, step]; kind: slider, percent, check,
## choice ([..., choices] where choices is an Array or the name of a Settings
## method returning one; string choices are shown via "SETTING_VALUE_<X>" keys
## or as-is for resolutions), action ([..., method]: a button calling it).
const DESKTOP_ONLY := ["display_mode", "renderer"]
const SCHEMA := {
	"SETTINGS_TAB_CONTROLS": [
		["input", "sensitivity_x", "SETTING_SENS_X", "slider", 0.1, 5.0, 0.05],
		["input", "sensitivity_y", "SETTING_SENS_Y", "slider", 0.1, 5.0, 0.05],
		["input", "touch_sensitivity", "SETTING_TOUCH_SENS", "slider", 0.1, 5.0, 0.05],
		["input", "invert_y", "SETTING_INVERT_Y", "check"],
		["input", "crouch_toggle", "SETTING_CROUCH_TOGGLE", "check"],
		["input", "sprint_toggle", "SETTING_SPRINT_TOGGLE", "check"],
		["input", "aim_toggle", "SETTING_AIM_TOGGLE", "check"],
		["input", "aim_assist", "SETTING_AIM_ASSIST", "check"],
		["input", "auto_fire", "SETTING_AUTO_FIRE", "check"],
		["input", "touch_layout", "SETTING_TOUCH_LAYOUT", "action", "open_touch_editor"],
	],
	"SETTINGS_TAB_VIDEO": [
		["video", "quality", "SETTING_QUALITY", "choice", ["low", "medium", "high", "ultra", "custom"]],
		["video", "display_mode", "SETTING_DISPLAY_MODE", "choice", ["windowed", "fullscreen", "exclusive"]],
		["video", "resolution", "SETTING_RESOLUTION", "choice", "resolution_options"],
		["video", "fov", "SETTING_FOV", "slider", 55.0, 85.0, 1.0],
		["video", "render_scale", "SETTING_RENDER_SCALE", "percent", 0.5, 1.0, 0.05],
		["video", "fps_cap", "SETTING_FPS_CAP", "choice", [30, 60, 90, 120]],
		["video", "shadows", "SETTING_SHADOWS", "check"],
		["video", "glow", "SETTING_GLOW", "check"],
		["video", "effects", "SETTING_EFFECTS", "percent", 0.25, 1.0, 0.05],
		["video", "anti_aliasing", "SETTING_ANTI_ALIASING", "choice", Settings.ANTI_ALIASING],
		["video", "adaptive_quality", "SETTING_ADAPTIVE_QUALITY", "check"],
		["video", "renderer", "SETTING_RENDERER", "choice", Settings.RENDERERS],
	],
	"SETTINGS_TAB_GAME": [
		["profile", "host_cap", "SETTING_HOST_CAP", "choice", "host_cap_choices"],
		["profile", "host_cap_check", "SETTING_HOST_CAP_CHECK", "action", "check_host_cap"],
		["profile", "browser_players", "SETTING_BROWSER_PLAYERS", "check"],
		["hud", "show_stats", "SETTING_SHOW_STATS", "check"],
		["updates", "check", "SETTING_UPDATES_CHECK", "check"],
	],
	"SETTINGS_TAB_AUDIO": [
		["audio", "master", "SETTING_VOL_MASTER", "percent", 0.0, 1.0, 0.05],
		["audio", "music", "SETTING_VOL_MUSIC", "percent", 0.0, 1.0, 0.05],
		["audio", "sfx", "SETTING_VOL_SFX", "percent", 0.0, 1.0, 0.05],
		["audio", "night_mode", "SETTING_NIGHT_MODE", "check"],
	],
	"SETTINGS_TAB_ACCESSIBILITY": [
		["accessibility", "hud_scale", "SETTING_HUD_SCALE", "percent", 0.8, 1.5, 0.05],
		["accessibility", "vignette", "SETTING_VIGNETTE", "percent", 0.0, 1.0, 0.05],
		["accessibility", "reduce_screen_shake", "SETTING_REDUCE_SHAKE", "check"],
		["accessibility", "reduce_flashes", "SETTING_REDUCE_FLASHES", "check"],
		["accessibility", "captions", "SETTING_CAPTIONS", "check"],
	],
}
## About tab credits: [what, who, license]. Names and licenses stay as they are.
const CREDITS := [
	["ABOUT_CREDIT_ICONS", "Delapouite, Lorc · game-icons.net", "CC BY 3.0"],
	["ABOUT_CREDIT_CHARACTERS", "Kenney (kenney.nl)", "CC0 1.0"],
	["ABOUT_CREDIT_ENVIRONMENT", "Quaternius (quaternius.com)", "CC0 1.0"],
	["ABOUT_CREDIT_FONTS", "Indian Type Foundry (Rajdhani), The Exo 2 Project Authors (Exo 2)", "SIL OFL 1.1"],
	["ABOUT_CREDIT_ENGINE", "Godot Engine contributors (godotengine.org)", "MIT"],
	["ABOUT_CREDIT_ONLINE", "Epic Online Services (Epic Games); EOSG plugin by Delano Lourenco", "EOS SDK License, MIT"],
]
const REPO_URL := "https://github.com/Khaledhassan12/Black-Site-13"
const REMAPPABLE := ["move_forward", "move_back", "move_left", "move_right", "jump", "sprint", "crouch", "reload",
		"switch_weapon", "weapon_1", "weapon_2", "grenade", "melee", "interact", "scoreboard"]

var _listening_action: String = ""
var _resolution_button: OptionButton
var _host_cap_button: Button
var _host_cap_check: HostCapCheck
var _tabs: TabContainer
var _controls: Dictionary = {}  ## "section/key" -> control, refreshed when a preset changes values
var _key_buttons: Dictionary = {}  ## action -> Button
var _touch_editor: TouchLayoutEditor
var _mode_row: HBoxContainer
var _accent_row: HBoxContainer
var _source_label: Label
var _preview: VBoxContainer


func _init() -> void:
	InputAdapter.apply_keymap()
	UiStyle.bind(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_restyle()
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	add_child(root)
	root.add_child(UiStyle.label("SETTINGS_TITLE", &"HeaderLabel"))
	var tabs := TabContainer.new()
	_tabs = tabs
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(tabs)
	for tab in SCHEMA:
		tabs.add_child(_build_tab(tab, SCHEMA[tab]))
	tabs.add_child(_build_appearance_tab())
	if not Platform.is_mobile():
		tabs.add_child(_build_keys_tab())
	tabs.add_child(_build_about_tab())
	Events.settings_changed.connect(_refresh_control)
	ColorEngine.changed.connect(_on_theme_changed)
	var done := UiStyle.menu_button("SETTINGS_DONE", &"PrimaryButton")
	done.alignment = HORIZONTAL_ALIGNMENT_CENTER
	done.custom_minimum_size.x = 260
	done.size_flags_horizontal = Control.SIZE_SHRINK_END
	done.pressed.connect(close)
	root.add_child(done)
	visible = false


## The touch layout editor, over the settings screen.
func open_touch_editor() -> void:
	if _touch_editor == null:
		_touch_editor = TouchLayoutEditor.new()
		add_child(_touch_editor)
	_touch_editor.open()


## The Appearance tab (dev tooling: screenshots of every theme).
func show_appearance() -> void:
	for i in _tabs.get_tab_count():
		if _tabs.get_tab_title(i) == tr("SETTINGS_TAB_APPEARANCE"):
			_tabs.current_tab = i
			return


func open() -> void:
	visible = true
	_refresh_host_cap_button()
	_refresh_appearance()
	var tab := Platform.get_user_arg("--settings-tab")  # dev: screenshots of a tab
	if tab.is_valid_int():
		_tabs.current_tab = clampi(tab.to_int(), 0, _tabs.get_tab_count() - 1)
	if Platform.user_args.has("--host-cap-check"):  # dev: the check, headless or on a device
		check_host_cap()


func close() -> void:
	_listening_action = ""
	if _host_cap_check != null:
		_host_cap_check.cancel()
	Settings.save_settings()
	visible = false
	closed.emit()


## Measures this phone (HostCapCheck) and applies what it found to the
## player count. Runs on the menu's 3D backdrop while the screen is open, so
## the answer is there by the time the player leaves the tab; in a match
## there is no stage, and the pick stands untouched.
func check_host_cap() -> void:
	if _host_cap_check != null:
		return  # already measuring
	var stage := get_tree().get_first_node_in_group(HostCapCheck.STAGE_GROUP) as Node3D
	if stage == null:
		_set_host_cap_text(tr("HOST_CAP_CHECK_UNAVAILABLE"))
		return
	_host_cap_check = HostCapCheck.new()
	add_child(_host_cap_check)
	_set_host_cap_text(tr("HOST_CAP_CHECK_BUSY"))
	if _host_cap_button != null:
		_host_cap_button.disabled = true
	var result: Dictionary = await _host_cap_check.run(stage)
	if is_instance_valid(_host_cap_check):
		_host_cap_check.queue_free()
	_host_cap_check = null
	if _host_cap_button != null:
		_host_cap_button.disabled = false
	_apply_host_cap(result)


## Saves the measurement and, when the device carries fewer players than the
## player picked, steps the setting down to what it does carry (and says so;
## it is a measurement, not an error).
func _apply_host_cap(result: Dictionary) -> void:
	if not result.get("ok", false):
		_set_host_cap_text(tr("HOST_CAP_CHECK_UNAVAILABLE"))
		return
	HostCapCheck.save_cached(result)
	var capacity: int = result.capacity
	var pick := MatchConfig.host_capacity()
	var now := HostCapCheck.sustained(pick, capacity)
	if now == pick:
		_set_host_cap_text(tr("HOST_CAP_CHECK_STANDS") % capacity)
		return
	Settings.set_value("profile", "host_cap", now)
	Settings.save_settings()
	_rebuild_host_cap_choice()
	_set_host_cap_text(tr("HOST_CAP_CHECK_LOWERED") % [capacity, now])


func _set_host_cap_text(text: String) -> void:
	if _host_cap_button != null:
		_host_cap_button.text = text


## The saved measurement of this device, if there is one.
func _refresh_host_cap_button() -> void:
	var cached := HostCapCheck.cached()
	_set_host_cap_text(tr("HOST_CAP_CHECK_SAVED") % int(cached.capacity) if not cached.is_empty()
			else tr("HOST_CAP_CHECK_RUN"))


## The count the check set is not one of the round numbers the setting
## offers, so the list is rebuilt around it (Settings.host_cap_choices lists
## the current value too).
func _rebuild_host_cap_choice() -> void:
	var opt := _controls.get("profile/host_cap") as OptionButton
	if opt == null:
		return
	var choices: Array = Settings.host_cap_choices()
	opt.clear()
	for c in choices:
		opt.add_item(_choice_label(c))
	opt.selected = maxi(choices.find(Settings.get_value("profile", "host_cap")), 0)
	for conn in opt.item_selected.get_connections():
		opt.item_selected.disconnect(conn.callable)
	opt.item_selected.connect(func(i: int) -> void:
		Settings.set_value("profile", "host_cap", choices[i])
		check_host_cap())


## The screen's own panel: the theme's base colour, re-applied when the theme
## changes under it (the screen stays open while the player picks one). The
## override below raises NOTIFICATION_THEME_CHANGED itself, so the guard keeps
## that from recursing.
var _restyling := false


func _restyle() -> void:
	if _restyling:
		return
	_restyling = true
	var style := StyleBoxFlat.new()
	# Opaque: at 0.94 the menu behind this screen showed through it, and its
	# cards were legible under the rows.
	style.bg_color = UiStyle.palette.bg
	style.set_content_margin_all(32)
	style.content_margin_left = 72
	add_theme_stylebox_override("panel", style)
	_restyling = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED and is_inside_tree():
		_restyle()


func _on_theme_changed(_palette: Palette) -> void:
	_refresh_appearance()


## Appearance: the colour engine (ThemeCatalogue). A pick applies at once, so
## the whole screen is the live preview, and the card under the chips shows
## the theme's roles side by side.
func _build_appearance_tab() -> Control:
	var scroll := ScrollContainer.new()
	scroll.name = tr("SETTINGS_TAB_APPEARANCE")
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", 24)
	scroll.add_child(margin)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 14)
	margin.add_child(column)
	_mode_row = HBoxContainer.new()
	_mode_row.add_theme_constant_override("separation", 8)
	column.add_child(_appearance_row("SETTING_THEME", _mode_row))
	_accent_row = HBoxContainer.new()
	_accent_row.add_theme_constant_override("separation", 8)
	column.add_child(_appearance_row("SETTING_THEME_ACCENT", _accent_row))
	_source_label = UiStyle.label("", &"DimLabel")
	column.add_child(_appearance_row("SETTING_THEME_SOURCE", _source_label))
	var card := PanelContainer.new()
	card.theme_type_variation = &"CardPanel"
	_preview = VBoxContainer.new()
	_preview.add_theme_constant_override("separation", 10)
	card.add_child(_preview)
	column.add_child(card)
	column.add_child(UiStyle.label("SETTING_THEME_NOTE", &"DimLabel"))
	_refresh_appearance()
	return scroll


func _appearance_row(title_key: String, content: Control) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var label := UiStyle.label(title_key)
	label.custom_minimum_size.x = 240
	row.add_child(label)
	row.add_child(content)
	return row


## Chips and the preview card, rebuilt from the theme that is live: on open,
## on every pick, and when Follow System picks up a new wallpaper.
func _refresh_appearance() -> void:
	if _mode_row == null:
		return
	for child: Node in _mode_row.get_children():
		child.queue_free()
	var mode := ColorEngine.mode()
	for pick: String in ThemeCatalogue.MODES:
		_mode_row.add_child(_chip("SETTING_THEME_" + pick.to_upper(), pick == mode,
				_pick_mode.bind(pick), Color(0.0, 0.0, 0.0, 0.0)))
	for child: Node in _accent_row.get_children():
		child.queue_free()
	var accents := ThemeCatalogue.accents(mode)
	for pick: String in accents:
		var spec: Dictionary = ThemeCatalogue.THEMES[mode]["accents"][pick]
		_accent_row.add_child(_chip("SETTING_ACCENT_" + pick.to_upper(), pick == ColorEngine.accent(),
				_pick_accent.bind(pick), spec["accent"]))
	_accent_row.get_parent().visible = not accents.is_empty()
	_source_label.text = tr("SETTING_THEME_SOURCE_" + ColorEngine.system_source().to_upper())
	_source_label.get_parent().visible = mode == ThemeCatalogue.SYSTEM
	_build_preview()


func _chip(text_key: String, on: bool, action: Callable, swatch: Color) -> Button:
	var b := UiStyle.menu_button(text_key, &"ChipButton")
	b.toggle_mode = true
	b.button_pressed = on
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(160, 42)
	if swatch.a > 0.0:
		# The accent itself as the chip's outline, so the swatch is the colour.
		b.add_theme_stylebox_override("normal",
				UiStyle.box(Color(UiStyle.palette.panel, 0.85), swatch, 2, UiStyle.SKEW, 16, 6))
	b.pressed.connect(action)
	return b


func _pick_mode(mode: String) -> void:
	ColorEngine.set_theme(mode)


func _pick_accent(accent: String) -> void:
	ColorEngine.set_theme(ColorEngine.mode(), accent)


## What the roles look like together, in the live theme.
func _build_preview() -> void:
	for child: Node in _preview.get_children():
		child.queue_free()
	var palette := UiStyle.palette
	# The card shows each role as the role it is: the title is the game's own
	# name from the ladder, so it never goes stale on its own.
	_preview.add_child(UiStyle.label("NAME_FULL", &"HeaderLabel"))
	_preview.add_child(UiStyle.label("SETTING_THEME_SAMPLE_BODY"))
	_preview.add_child(UiStyle.label("SETTING_THEME_SAMPLE_DIM", &"DimLabel"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	# A live-looking pair: the primary button with its accent fill and on-accent
	# label, and a chip in its chosen state. Disabled ones read as switched off
	# and would sell the opposite of what the card is for.
	var sample := UiStyle.menu_button("SETTING_THEME_SAMPLE_BUTTON", &"PrimaryButton")
	sample.custom_minimum_size = Vector2(200, 50)
	sample.focus_mode = Control.FOCUS_NONE
	row.add_child(sample)
	# A chip is not a button: the same accent, but a tinted plate with an
	# accent border and the accent's ink, so the card shows the difference
	# between the big button and a selectable chip.
	var chip := UiStyle.menu_button("SETTING_THEME_SAMPLE_TEAMS", &"ChipButton")
	chip.toggle_mode = true
	chip.button_pressed = true
	chip.focus_mode = Control.FOCUS_NONE
	chip.custom_minimum_size = Vector2(160, 42)
	var face := UiStyle.box(Color(palette.accent, 0.18), palette.accent, 1, UiStyle.SKEW, 16, 6)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		chip.add_theme_stylebox_override(state, face)
	for slot in ["font_color", "font_pressed_color", "font_hover_pressed_color", "font_hover_color"]:
		chip.add_theme_color_override(slot, palette.accent_ink)
	row.add_child(chip)
	# The two default teams, as the HUD and the scoreboard draw them: the
	# team's own colour on the theme's team plate.
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", UiStyle.box(palette.team_plate, Color.TRANSPARENT, 0,
			UiStyle.SKEW, 10, 4))
	var shapes := HBoxContainer.new()
	shapes.add_theme_constant_override("separation", 8)
	for team in 2:
		var shape := TextureRect.new()
		shape.texture = UiStyle.team_shape_texture(team, 28)
		shape.custom_minimum_size = Vector2(28, 28)
		shape.self_modulate = UiStyle.team(team)
		shapes.add_child(shape)
	plate.add_child(shapes)
	row.add_child(plate)
	_preview.add_child(row)


func _build_tab(tab_name: String, rows: Array) -> Control:
	var scroll := ScrollContainer.new()
	scroll.name = tr(tab_name)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 32)
	grid.add_theme_constant_override("v_separation", 14)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	for row in rows:
		if row[1] in DESKTOP_ONLY and not Settings.has_window_modes():
			continue
		var label := Label.new()
		label.text = row[2]
		label.custom_minimum_size.x = 340
		grid.add_child(label)
		var control := _control_for(row)
		_controls[row[0] + "/" + row[1]] = control
		grid.add_child(control)
	return scroll


func _control_for(row: Array) -> Control:
	var section: String = row[0]
	var key: String = row[1]
	match row[3]:
		"action":
			var button := UiStyle.menu_button("SETTINGS_EDIT")
			button.custom_minimum_size = Vector2(200, 44)
			button.pressed.connect(Callable(self, row[4]))
			if row[1] == "host_cap_check":
				# The button carries the measurement's result, so it needs the
				# column's width to show a sentence.
				button.custom_minimum_size = Vector2(260, 44)
				button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				button.alignment = HORIZONTAL_ALIGNMENT_LEFT
				_host_cap_button = button
				_refresh_host_cap_button()
			return button
		"check":
			var check := CheckButton.new()
			check.button_pressed = bool(Settings.get_value(section, key))
			check.toggled.connect(func(on: bool) -> void: Settings.set_value(section, key, on))
			return check
		"choice":
			var value: Variant = Settings.get_value(section, key)
			var opt := OptionButton.new()
			opt.custom_minimum_size.x = 260
			var choices: Array = row[4] if row[4] is Array else Settings.call(row[4])
			for c in choices:
				opt.add_item(_choice_label(c))
			opt.selected = maxi(choices.find(value if value is String else int(value)), 0)
			opt.item_selected.connect(func(i: int) -> void:
				Settings.set_value(section, key, choices[i])
				if key == "display_mode":
					_rebuild_resolution_choices()
				elif key == "host_cap":
					check_host_cap())
			if key == "resolution":
				_resolution_button = opt
			return opt
		_:
			var value: Variant = Settings.get_value(section, key)
			var box := HBoxContainer.new()
			box.add_theme_constant_override("separation", 12)
			var slider := HSlider.new()
			slider.min_value = row[4]
			slider.max_value = row[5]
			slider.step = row[6]
			slider.value = float(value)
			slider.custom_minimum_size = Vector2(360, 40)
			var readout := Label.new()
			readout.custom_minimum_size.x = 70
			var percent: bool = row[3] == "percent"
			var show := func(v: float) -> void:
				readout.text = "%d%%" % roundi(v * 100.0) if percent else ("%.2f" % v if row[6] < 1.0 else "%d" % v)
			show.call(slider.value)
			box.set_meta("show", show)
			slider.value_changed.connect(func(v: float) -> void:
				show.call(v)
				Settings.set_value(section, key, v))
			box.add_child(slider)
			box.add_child(readout)
			return box


## Version, credits (CC BY assets need visible credit) and licenses.
func _build_about_tab() -> Control:
	var scroll := ScrollContainer.new()
	scroll.name = tr("SETTINGS_TAB_ABOUT")
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 10)
	# Keep the licence column clear of the scroll bar.
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_child(box)
	scroll.add_child(margin)
	box.add_child(UiStyle.label("MENU_TITLE", &"HeaderLabel"))
	box.add_child(UiStyle.label(tr("ABOUT_VERSION") % BuildInfo.display_string(), &"DimLabel"))
	var heading := UiStyle.label("ABOUT_CREDITS")
	heading.add_theme_font_size_override("font_size", 26)
	box.add_child(heading)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	for c: Array in CREDITS:
		grid.add_child(UiStyle.label(c[0]))
		var who := UiStyle.label(c[1], &"DimLabel")
		who.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		who.autowrap_mode = TextServer.AUTOWRAP_WORD
		who.custom_minimum_size.x = 380
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(who)
		var license := UiStyle.label(c[2], &"DimLabel")
		license.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		grid.add_child(license)
	var note := UiStyle.label("ABOUT_LICENSE", &"DimLabel")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD
	box.add_child(note)
	var link := UiStyle.menu_button("ABOUT_SOURCE")
	link.custom_minimum_size = Vector2(320, 44)
	link.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	link.pressed.connect(func() -> void: OS.shell_open(REPO_URL))
	box.add_child(link)
	return scroll


func _build_keys_tab() -> Control:
	var scroll := ScrollContainer.new()
	scroll.name = tr("SETTINGS_TAB_KEYS")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 32)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	for action: String in REMAPPABLE:
		var label := Label.new()
		label.text = "ACTION_" + action.to_upper()
		label.custom_minimum_size.x = 340
		grid.add_child(label)
		var button := Button.new()
		button.custom_minimum_size = Vector2(200, 40)
		button.text = InputAdapter.key_name(action)
		button.pressed.connect(func() -> void:
			_listening_action = action
			button.text = tr("SETTINGS_PRESS_KEY"))
		grid.add_child(button)
		_key_buttons[action] = button
	var reset := Button.new()
	reset.text = "SETTINGS_RESET_KEYS"
	reset.pressed.connect(func() -> void:
		Settings.set_value("input", "keymap", {})
		InputAdapter.apply_keymap()
		_refresh_keys())
	grid.add_child(reset)
	return scroll


func _input(event: InputEvent) -> void:
	if _listening_action.is_empty():
		# Back / Escape closes the screen (the touch layout editor first).
		if visible and event.is_action_pressed("ui_cancel") \
				and not (_touch_editor != null and _touch_editor.visible):
			get_viewport().set_input_as_handled()
			close()
		return
	if not event is InputEventKey or not event.pressed:
		return
	get_viewport().set_input_as_handled()
	if event.keycode != KEY_ESCAPE:
		var keymap: Dictionary = (Settings.get_value("input", "keymap") as Dictionary).duplicate()
		keymap[_listening_action] = event.physical_keycode
		Settings.set_value("input", "keymap", keymap)
		InputAdapter.apply_keymap()
	_listening_action = ""
	_refresh_keys()


func _refresh_keys() -> void:
	for action in _key_buttons:
		_key_buttons[action].text = InputAdapter.key_name(action)


static func _choice_label(c: Variant) -> String:
	if c is String:
		var r := Settings.parse_resolution(c)
		if r != Vector2i.ZERO:
			return "%d × %d" % [r.x, r.y]
		return TranslationServer.translate("SETTING_VALUE_" + String(c).to_upper())
	return str(c)


## Windowed and fullscreen offer different resolutions (16:9 vs the screen's).
func _rebuild_resolution_choices() -> void:
	if _resolution_button == null:
		return
	var choices: Array = Settings.resolution_options()
	_resolution_button.clear()
	for c in choices:
		_resolution_button.add_item(_choice_label(c))
	var current: String = Settings.get_value("video", "resolution")
	if not choices.has(current):
		Settings.set_value("video", "resolution", "native")
		current = "native"
	_resolution_button.selected = maxi(choices.find(current), 0)
	# Re-bind the handler to the new list.
	for conn in _resolution_button.item_selected.get_connections():
		_resolution_button.item_selected.disconnect(conn.callable)
	_resolution_button.item_selected.connect(func(i: int) -> void: Settings.set_value("video", "resolution", choices[i]))


## Keeps a control in step when its value changes elsewhere (presets).
func _refresh_control(section: String, key: String, value: Variant) -> void:
	var c: Control = _controls.get(section + "/" + key)
	if c == null:
		return
	if c is CheckButton:
		(c as CheckButton).set_pressed_no_signal(bool(value))
	elif c is OptionButton:
		var opt := c as OptionButton
		for i in opt.item_count:
			if opt.get_item_text(i) == _choice_label(value):
				opt.select(i)
	elif c is HBoxContainer:
		var slider := c.get_child(0) as HSlider
		if slider != null and not is_equal_approx(slider.value, float(value)):
			slider.set_value_no_signal(float(value))
			(c.get_meta("show") as Callable).call(float(value))
