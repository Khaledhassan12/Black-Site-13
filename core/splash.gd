extends CanvasLayer
## The branded boot screen: the studio splash, then the real work of opening
## the menu (cold-start research, 2026-12-15).
##
## The bar only ever shows work that is actually happening. The menu scene is
## loaded on a worker thread and reports its own fraction, so the bar is real
## for that phase. Shader and pipeline compilation has no "x of y" in Godot:
## the engine only exposes how many pipelines have been compiled so far, with
## no total, so that phase shows the count and an activity sweep instead of an
## invented percentage, and it ends when the pipelines stop arriving rather
## than when a timer runs out.
##
## The engine's own boot splash draws the same image on the same background
## (project.godot, application/boot_splash), so the handover from it to this
## screen has nothing to cut between.

## The brand mark. One file, drawn by both the engine's own splash
## (project.godot, application/boot_splash/image) and this screen, so replacing
## the logo is a one-file swap.
##
## The art is a landscape composition, 2400x1080, and it has to stay one: the
## game boots locked to landscape (project.godot, handheld/orientation = sensor
## landscape) and the phone presents about 2.2:1, so a portrait canvas drawn to
## cover shows only the middle of its height. 1.0.3 shipped a 2160x4800 portrait
## splash and the top of the 13B was cut off on his phone for exactly that
## reason. On this art the block (mark, name, credit) occupies y 240..800 and
## x 858..1542, which keeps it whole from 16:9 to 21:9 under cover, and the
## progress row below sits at the viewport centre + 206 px, clear of the block
## and above the horizon.
const IMAGE := "res://art/splash/boot_splash.png"
## The boot is the brand's own moment: it draws in the gold palette even
## when the player picked another theme, because the palette is not resolved
## yet (Settings loads after this autoload). The colours come from the
## catalogue rather than from here, so there is one place to change them.
var _brand := ThemeCatalogue.palette(ThemeCatalogue.DEFAULT_MODE,
		ThemeCatalogue.default_accent(ThemeCatalogue.DEFAULT_MODE))
## Frames without a new pipeline that end the shader phase (about 0.35 s).
const QUIET_FRAMES := 21
## Hard cap, so a project that keeps compiling specializations in the
## background cannot hold the menu hostage.
const SHADER_PHASE_MAX_S := 6.0
## Hard cap on the world stage. The menu keeps its own scene if the map fails
## to load, so a failed load must never leave this screen up: the splash closes
## on the cap and the menu is simply there without its backdrop.
const WORLD_PHASE_MAX_S := 12.0
const FADE_S := 0.25

var _root: Control
var _track: Control
var _bar: ProgressBar
var _sweep: ColorRect
var _status: Label
var _sweep_t := 0.0


func _ready() -> void:
	layer = 128
	visible = false
	_build()


## Whether the branded screen should run at all: not for a dedicated server,
## not without a renderer, and not for automated captures, which want the
## scene itself rather than a splash over it.
func available() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	if Platform.is_dedicated_server():
		return false
	if Platform.user_args.has("--shot"):
		return false
	return true


## Loads `scene_path` behind the splash and hands over to it when its first
## frames have compiled.
func boot(scene_path: String) -> void:
	if not available():
		get_tree().change_scene_to_file.call_deferred(scene_path)
		return
	visible = true
	_root.modulate.a = 1.0
	_status.text = "Preparing"
	_bar.visible = true
	_sweep.visible = false
	_bar.value = 0.0
	ResourceLoader.load_threaded_request(scene_path, "PackedScene")
	var progress: Array = []
	var status := ResourceLoader.THREAD_LOAD_IN_PROGRESS
	while status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		status = ResourceLoader.load_threaded_get_status(scene_path, progress)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			if progress.size() > 0:
				_bar.value = float(progress[0]) * 100.0
			await get_tree().process_frame
	if status != ResourceLoader.THREAD_LOAD_LOADED:
		Log.w("boot", "menu scene did not load (status %d)" % status)
		get_tree().change_scene_to_file(scene_path)
		await _close()
		return
	get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(scene_path) as PackedScene)
	await get_tree().process_frame
	await _wait_for_pipelines()
	await _wait_for_world()
	_status.text = "Ready"
	await get_tree().create_timer(0.2).timeout
	await _close()


func _process(delta: float) -> void:
	if not _sweep.visible:
		return
	# An activity sweep inside the bar's track: it says "working", never "how
	# far", because the engine cannot say how far.
	_sweep_t += delta
	var track := _track.size.x
	_sweep.position.x = fmod(_sweep_t * 420.0, track + _sweep.size.x) - _sweep.size.x


## Real work, real end: the engine has no total to divide by, so this phase
## ends when the pipelines stop arriving.
func _wait_for_pipelines() -> void:
	_bar.visible = false
	_sweep.visible = true
	_status.text = "Compiling shaders"
	var last := _pipelines()
	var quiet := 0
	var started := Time.get_ticks_msec()
	while quiet < QUIET_FRAMES:
		await get_tree().process_frame
		var n := _pipelines()
		if n != last:
			last = n
			quiet = 0
			_status.text = "Compiling shaders (%d)" % n
		else:
			quiet += 1
		if Time.get_ticks_msec() - started > int(SHADER_PHASE_MAX_S * 1000.0):
			break


## Loading world: the menu builds its 3D backdrop on a worker thread of its
## own and tells us when the map is in the tree (MenuBackdrop.backdrop_ready),
## so this stage ends on that, with the loader's own fraction on the bar.
func _wait_for_world() -> void:
	var backdrop := get_tree().get_first_node_in_group(MenuBackdrop.GROUP)
	if backdrop == null:
		return
	if backdrop.is_backdrop_ready():
		return
	_bar.visible = true
	_sweep.visible = false
	_bar.value = 0.0
	_status.text = "Loading world"
	var progress: Array = []
	var started := Time.get_ticks_msec()
	while not backdrop.is_backdrop_ready():
		if Time.get_ticks_msec() - started > int(WORLD_PHASE_MAX_S * 1000.0):
			Log.w("boot", "world stage capped, menu is up without the backdrop")
			return
		if ResourceLoader.load_threaded_get_status(MenuBackdrop.station_path(), progress) \
				== ResourceLoader.THREAD_LOAD_IN_PROGRESS and progress.size() > 0:
			_bar.value = float(progress[0]) * 100.0
		await get_tree().process_frame
	_bar.value = 100.0


## Pipelines compiled so far, without the background specializations, which
## keep arriving during play and are not part of the wait.
func _pipelines() -> int:
	return (int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS))
		+ int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH))
		+ int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE))
		+ int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)))


func _close() -> void:
	var tween := create_tween()
	tween.tween_property(_root, "modulate:a", 0.0, FADE_S)
	await tween.finished
	visible = false


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = _brand.bg
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg)
	# The same mark at the same size the engine's own splash draws it, so the
	# two are indistinguishable when one hands over to the other.
	var art := TextureRect.new()
	art.texture = load(IMAGE)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(art)
	# The progress row sits under the studio line in the art, centred by anchors so it holds
	# on any screen the game runs on.
	_track = Control.new()
	_track.anchor_left = 0.5
	_track.anchor_right = 0.5
	_track.anchor_top = 0.5
	_track.anchor_bottom = 0.5
	_track.offset_left = -210.0
	_track.offset_right = 210.0
	_track.offset_top = 206.0
	_track.offset_bottom = 212.0
	_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_track)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.max_value = 100.0
	_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_track.add_child(_bar)
	_sweep = ColorRect.new()
	_sweep.color = Color(_brand.accent, 0.55)
	_sweep.size = Vector2(96, 6)
	_sweep.position = Vector2(0, 0)
	_sweep.visible = false
	_sweep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_track.add_child(_sweep)
	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.anchor_left = 0.5
	_status.anchor_right = 0.5
	_status.anchor_top = 0.5
	_status.anchor_bottom = 0.5
	_status.offset_left = -300.0
	_status.offset_right = 300.0
	_status.offset_top = 224.0
	_status.offset_bottom = 252.0
	_status.add_theme_color_override("font_color", _brand.text_dim)
	_status.add_theme_font_size_override("font_size", 20)
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_status)
