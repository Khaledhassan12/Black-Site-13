class_name MenuBackdrop
extends Node3D
## Main-menu backdrop: Meridian Station (baked lighting) under a slow
## orbiting camera, with a few characters running laps. Presentation only.
##
## The map is not built in _ready. This node is the menu scene's first child,
## so its _ready runs before main_menu.gd builds a single button, and building
## the map here held the whole menu, and the engine's splash, behind the map's
## load and its shader pipelines (cold-start research, 2026-12-15).
##
## Instead the menu opens on a still of this same view, rendered once by
## tools/backdrop_capture and committed as ui/main_menu/backdrop_still.png.
## The live map starts a couple of frames later, loads on a worker thread, and
## fades the still out when it is in, so the first frame is never empty and the
## swap has nothing to jump between: the still is rendered from this camera at
## t = 0, and the camera starts at t = 0.

## Group the boot splash finds the backdrop in, to wait for the world.
const GROUP := "menu_backdrop"
signal backdrop_ready

const RUNNERS := 4
## Runner tints come from the theme (Palette.glow), so the menu's figures
## wear the accent of whatever theme is live.
## The still the menu opens on.
const STILL := "res://ui/main_menu/backdrop_still.png"
## Frames the menu gets to itself before the live map starts loading.
const BACKDROP_DELAY_FRAMES := 2
## How long the still takes to fade out once the live map is in.
const FADE_S := 0.4
## Behind the menu when there is no still and the map is not in yet: the
## menu's own dark base, not the engine's grey clear colour.
## Behind the menu before the still or the map is in: the theme's own base.
const CAMERA_FOV := 62.0

var _camera := Camera3D.new()
var _runners: Array[PlayerVisual] = []
var _blobs := BlobShadows.new()
var _time: float = 0.0
var _station: Node3D = null
var _station_path := ""
var _loading := false
var _still: TextureRect = null
var _clear_color := Color.BLACK


func _ready() -> void:
	# HostCapCheck measures on this stage (Settings > Game > player count).
	add_to_group(HostCapCheck.STAGE_GROUP)
	add_to_group(GROUP)
	_camera.fov = CAMERA_FOV
	_camera.current = true
	add_child(_camera)
	_blobs.floor_at_feet = true
	add_child(_blobs)
	_time = 0.0  # the angle the still was rendered from
	_clear_color = RenderingServer.get_default_clear_color()
	RenderingServer.set_default_clear_color(UiStyle.palette.bg)
	_show_still()
	_process(0.0)
	_start_backdrop()


## The still sits under the menu's own shade and buttons: it is this node's
## child, and this node is the menu scene's first child, so it draws first.
func _show_still() -> void:
	if not ResourceLoader.exists(STILL):
		return
	_still = TextureRect.new()
	_still.texture = load(STILL)
	_still.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_still.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_still.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_still.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Behind the menu, in a layer of its own: a Control child of a Node3D is
	# drawn after the plain Controls that come later in the tree, so adding the
	# still straight to this node put a full-screen picture over every button
	# on the menu for as long as it was up.
	var behind := CanvasLayer.new()
	behind.layer = -1
	add_child(behind)
	behind.add_child(_still)


func _start_backdrop() -> void:
	for i in BACKDROP_DELAY_FRAMES:
		await get_tree().process_frame
	if not is_inside_tree():
		return
	_station_path = Maps.LIST[Maps.DEFAULT].presentation
	ResourceLoader.load_threaded_request(_station_path, "PackedScene")
	_loading = true


func _process(delta: float) -> void:
	_time += delta
	_camera.transform = camera_transform(_time)
	for i in _runners.size():
		_runners[i].update_from(null, runner_state(i, _time), 1.0, _time)
	if _blobs.visible:
		var feet := PackedVector3Array()
		for v in _runners:
			feet.append(v.global_position)
		_blobs.show_at(feet)
	if _loading:
		_poll_backdrop()


func _poll_backdrop() -> void:
	var status := ResourceLoader.load_threaded_get_status(_station_path)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	_loading = false
	if status != ResourceLoader.THREAD_LOAD_LOADED:
		# No blocking retry: the menu is already up, and a map that failed to
		# load once would only stall it again.
		Log.w("menu", "backdrop did not load (status %d)" % status)
		RenderingServer.set_default_clear_color(_clear_color)
		return
	_show_backdrop(ResourceLoader.load_threaded_get(_station_path) as PackedScene)


func _show_backdrop(scene: PackedScene) -> void:
	if scene == null:
		RenderingServer.set_default_clear_color(_clear_color)
		return
	_station = scene.instantiate() as Node3D
	add_child(_station)
	_apply_look()
	Events.settings_changed.connect(_on_settings_changed)
	for i in RUNNERS:
		var v := PlayerVisual.new()
		add_child(v)
		v.setup("", false, UiStyle.palette.glow[i % UiStyle.palette.glow.size()], i)
		v.hide_nameplate()
		_runners.append(v)
	RenderingServer.set_default_clear_color(_clear_color)
	_process(0.0)
	_fade_still()
	backdrop_ready.emit()


func _apply_look() -> void:
	if _station == null:
		return
	RenderLayers.light_dynamic_with_baked_lights(_station, Settings.video("lights") == true)
	Settings.apply_environment(_station)
	for light in _station.find_children("*", "DirectionalLight3D", true, false):
		(light as DirectionalLight3D).shadow_enabled = Settings.video("shadows")


func _on_settings_changed(section: String, _key: String, _value: Variant) -> void:
	if section == "video" and is_inside_tree():
		_apply_look()


func _fade_still() -> void:
	if _still == null:
		return
	var still := _still
	_still = null
	var tween := create_tween()
	tween.tween_property(still, "modulate:a", 0.0, FADE_S)
	tween.tween_callback(still.queue_free)


# ---- the view, shared with tools/backdrop_capture -------------------------


## Whether the map is in the tree yet, for the boot splash's Loading world.
func is_backdrop_ready() -> bool:
	return _station != null


## The map scene this backdrop loads, so the splash can read the loader's own
## fraction for it while it waits.
static func station_path() -> String:
	return Maps.LIST[Maps.DEFAULT].presentation


## The menu camera at `t` seconds: a slow half-height orbit around the ion
## core, aimed right of it so the core sits beside the menu column.
static func camera_transform(t: float) -> Transform3D:
	var a := t * 0.045
	var pos := Vector3(sin(a) * 23.0, 8.5 + sin(t * 0.11) * 0.8, cos(a) * 17.0)
	var right := Vector3(cos(a), 0.0, -sin(a))
	return Transform3D(Basis(), pos).looking_at(Vector3(0.0, 2.0, 0.0) - right * 6.0, Vector3.UP)


## Runner `i` of the menu's lap at `t` seconds. The still is rendered with the
## same poses, so the characters do not pop in when the live map arrives.
static func runner_state(i: int, t: float) -> PlayerSimState:
	var dir := 1.0 if i % 2 == 0 else -1.0
	var r := 6.5 + 1.2 * i
	var w := 5.0 / r * dir
	var at := t * w + i * 1.7
	var s := PlayerSimState.new()
	s.position = Vector3(cos(at) * r, 0.0, sin(at) * r * 0.8)
	s.velocity = Vector3(-sin(at) * r, 0.0, cos(at) * r * 0.8) * w
	s.yaw = atan2(s.velocity.x, s.velocity.z) + PI
	s.move_state = PlayerSimState.Move.GROUND
	s.alive = true
	return s
