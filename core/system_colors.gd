class_name SystemColors
extends RefCounted
## What the device says about its own colours, for Follow System.
##
## On Android 12+ the platform publishes the Material You tonal palettes the
## wallpaper seed expands to: `android.R.color.system_accent1_*` (primary),
## `system_accent2_*` and `system_accent3_*` (secondary, tertiary), and
## `system_neutral1_*` / `system_neutral2_*` (surfaces). They are the same
## resources Material's DynamicColors reads, so Follow System drives the game
## from the phone's own palette rather than an approximation of it.
##
## Godot cannot read them by itself. `DisplayServer.get_accent_color()` is
## implemented on Android, but it resolves the app theme's `colorAccent`, and
## the app theme Godot generates is `Theme.DeviceDefault.NoActionBar`, whose
## accent is the device's default one and not the wallpaper's. So the app
## build carries a small Java class (addons/blacksite13_android/plugin.gd writes
## it at export time) and this script calls it through JavaClassWrapper.
##
## Without that class, or below API 31, it falls back to DisplayServer's
## accent and base colours and builds the tonal ramps from that one colour.
## `source` says which happened and Settings › Appearance shows it.

const JAVA_CLASS := "com.godot.game.BlackSite13SystemColors"
## Tones per ramp: every tenth, which is what the game's roles ask for.
const RAMPS := [0, 10, 20, 30, 40, 50, 60, 70, 80, 90, 100]
## Group ids in the Java class's triples: (group, tone, ARGB).
const GROUPS := {1: "accent1", 2: "accent2", 3: "accent3", 4: "neutral1", 5: "neutral2"}


## {source, dark, tones} where tones is {"accent1_40": Color, …}; empty when
## the platform offers nothing at all.
static func read() -> Dictionary:
	var report := _from_android()
	if report.is_empty():
		report = _from_display_server()
	return report


## True when Follow System has real platform colours to follow.
static func available() -> bool:
	return not read().is_empty()


static func _from_android() -> Dictionary:
	if OS.get_name() != "Android":
		return {}
	var java: Object = JavaClassWrapper.wrap(JAVA_CLASS)
	if java == null or not _has(java, "tones"):
		return {}
	var data: Variant = java.call("tones")
	if not data is PackedInt32Array:
		return {}
	var packed := data as PackedInt32Array
	var tones := {}
	var i := 0
	while i + 2 < packed.size():
		var group := str(GROUPS.get(packed[i], "accent1"))
		tones["%s_%d" % [group, packed[i + 1]]] = _argb(packed[i + 2])
		i += 3
	if tones.is_empty():
		return {}
	return {"source": "wallpaper", "dark": DisplayServer.is_dark_mode(), "tones": tones}


static func _has(java: Object, method: String) -> bool:
	for entry: Dictionary in java.get_java_method_list():
		if str(entry.get("name", "")) == method:
			return true
	return false


## Java hands over ARGB ints, which arrive signed.
static func _argb(value: int) -> Color:
	var rgb := value & 0xFFFFFF
	return Color(((rgb >> 16) & 0xFF) / 255.0, ((rgb >> 8) & 0xFF) / 255.0, (rgb & 0xFF) / 255.0)


## Desktop and browser: the OS accent where the platform implements it
## (macOS, Windows, Linux X11/Wayland), the tonal ramps built from it.
static func _from_display_server() -> Dictionary:
	var accent := DisplayServer.get_accent_color()
	if accent.a == 0.0:
		accent = DisplayServer.get_base_color()
	if accent.a == 0.0:
		return {}
	return {"source": "accent", "dark": DisplayServer.is_dark_mode(), "tones": ramps(accent)}


## A tonal palette per ramp, from one seed colour: the seed itself for
## accent1, quieter and turned versions for the rest, and near-greys for the
## surfaces, which is how Material 3's neutral ramps sit next to an accent.
static func ramps(seed: Color) -> Dictionary:
	var tones := {}
	var h := Tonal.hue(seed)
	var c := Tonal.chroma(seed)
	for tone: int in RAMPS:
		var l := tone / 100.0
		tones["accent1_%d" % tone] = Tonal.tone(seed, l)
		tones["accent2_%d" % tone] = Tonal.oklch(l, c * 0.42, h)
		tones["accent3_%d" % tone] = Tonal.oklch(l, c * 0.6, h + 60.0)
		tones["neutral1_%d" % tone] = Tonal.oklch(l, c * 0.04, h)
		tones["neutral2_%d" % tone] = Tonal.oklch(l, c * 0.08, h)
	return tones
