extends Node
## The colour engine (autoload `ColorEngine`, loaded before `UiStyle`, which
## builds its Theme from this). It owns which theme is live, resolves it from
## Settings, and swaps it in one step: the new Palette and the Theme built
## from it land together, then everything that draws reads the new roles. A
## change made from the pause menu mid-match therefore never leaves half the
## screen on the old palette.

signal changed(palette: Palette)

const SECTION := "appearance"

var _palette: Palette
## The platform's last report, kept so Follow System does not re-read the
## wallpaper every time the settings screen opens.
var _system: Dictionary = {}


func _ready() -> void:
	Events.settings_changed.connect(_on_setting_changed)
	_palette = _resolve()
	LauncherIcon.apply(mode(), _palette.dark)
	Log.i("theme", "theme: %s (%s)" % [_describe(_palette), "dark" if _palette.dark else "light"])


func palette() -> Palette:
	return _palette


func mode() -> String:
	var picked := str(Settings.get_value(SECTION, "mode"))
	return picked if ThemeCatalogue.MODES.has(picked) else ThemeCatalogue.DEFAULT_MODE


func accent() -> String:
	return str(Settings.get_value(SECTION, "accent"))


## What Follow System is following right now: "wallpaper" (the phone's
## Material You palette), "accent" (one colour the system reports) or "none".
func system_source() -> String:
	if _system.is_empty():
		_system = SystemColors.read()
	return str(_system.get("source", "none"))


## The player picked a mode; a hand-made one keeps its own accent.
func set_theme(new_mode: String, new_accent := "") -> void:
	var pick := new_accent if not new_accent.is_empty() else ThemeCatalogue.default_accent(new_mode)
	Settings.set_value(SECTION, "accent", pick)
	Settings.set_value(SECTION, "mode", new_mode)


## Re-reads the platform's colours. The wallpaper can change while the game
## sits in the background, and a phone reports the new palette when the app
## comes back, so Follow System picks it up then.
func refresh_system() -> void:
	_system = SystemColors.read()
	if mode() == ThemeCatalogue.SYSTEM:
		_apply()


func _notification(what: int) -> void:
	if what != NOTIFICATION_APPLICATION_FOCUS_IN and what != NOTIFICATION_WM_WINDOW_FOCUS_IN:
		return
	if _palette != null and mode() == ThemeCatalogue.SYSTEM:
		refresh_system()


func _on_setting_changed(section: String, key: String, _value: Variant) -> void:
	if section != SECTION or (key != "mode" and key != "accent"):
		return
	_apply()


func _resolve() -> Palette:
	if mode() == ThemeCatalogue.SYSTEM:
		if _system.is_empty():
			_system = SystemColors.read()
		return ThemeCatalogue.system_palette(_system)
	return ThemeCatalogue.palette(mode(), accent())


func _apply() -> void:
	_palette = _resolve()
	LauncherIcon.apply(mode(), _palette.dark)
	UiStyle.set_palette(_palette)
	_repaint(get_tree().root)
	changed.emit(_palette)
	Log.i("theme", "theme: %s" % _describe(_palette))


static func _describe(p: Palette) -> String:
	return p.id if p.accent_id.is_empty() else "%s/%s" % [p.id, p.accent_id]


## Anything that draws with the palette (the HUD, the menu tiles) repaints
## now rather than on its next state change, so no frame shows the old theme.
func _repaint(node: Node) -> void:
	if node is CanvasItem:
		(node as CanvasItem).queue_redraw()
	for child: Node in node.get_children():
		_repaint(child)
