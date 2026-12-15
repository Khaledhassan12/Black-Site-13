extends Node3D
## Main-menu backdrop: Meridian Station (baked lighting) under a slow
## orbiting camera, with a few characters running laps. Presentation only.
##
## The map is not loaded in _ready: this node is the menu scene's first child,
## so its _ready runs before main_menu.gd builds a single button, and a
## blocking load here held the whole menu, and the engine's splash, behind the
## map's load and its shader pipelines (cold-start research, 2026-12-15). The
## backdrop starts a couple of frames later and loads on a worker thread, so
## the menu is usable first and the map arrives after it. The look is the same.

const RUNNERS := 4
const COLORS := [Color(0.31, 0.89, 1.0), Color(1.0, 0.6, 0.24), Color(0.36, 0.95, 0.63), Color(0.85, 0.5, 1.0)]
## Frames the menu gets to itself before the backdrop starts loading.
const BACKDROP_DELAY_FRAMES := 2
## Behind the menu until the map is in: the menu's own dark base, not the
## engine's grey clear colour showing through for a few frames.
const EMPTY_BG := Color(0.027, 0.043, 0.07)

var _camera := Camera3D.new()
var _runners: Array[PlayerVisual] = []
var _blobs := BlobShadows.new()
var _time: float = 0.0
var _station: Node3D = null
var _station_path := ""
var _loading := false
var _clear_color := Color.BLACK


func _ready() -> void:
	_camera.fov = 62.0
	_camera.current = true
	add_child(_camera)
	_blobs.floor_at_feet = true
	add_child(_blobs)
	_time = randf() * 100.0
	_clear_color = RenderingServer.get_default_clear_color()
	RenderingServer.set_default_clear_color(EMPTY_BG)
	_process(0.0)
	_start_backdrop()


## Two frames first, so the menu's own UI is built and drawn, then the map
## loads on a worker thread instead of stalling the frame it lands on.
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
	# Camera: a slow half-height orbit around the ion core.
	var a := _time * 0.045
	_camera.position = Vector3(sin(a) * 23.0, 8.5 + sin(_time * 0.11) * 0.8, cos(a) * 17.0)
	# Aim right of the core so it sits beside the menu column, not under it.
	var right := Vector3(cos(a), 0.0, -sin(a))
	_camera.look_at(Vector3(0.0, 2.0, 0.0) - right * 6.0)
	# Runners lap the floor ring around the core in both directions.
	for i in _runners.size():
		var dir := 1.0 if i % 2 == 0 else -1.0
		var r := 6.5 + 1.2 * i
		var w := 5.0 / r * dir
		var t := _time * w + i * 1.7
		var s := PlayerSimState.new()
		s.position = Vector3(cos(t) * r, 0.0, sin(t) * r * 0.8)
		s.velocity = Vector3(-sin(t) * r, 0.0, cos(t) * r * 0.8) * w
		s.yaw = atan2(s.velocity.x, s.velocity.z) + PI
		s.move_state = PlayerSimState.Move.GROUND
		s.alive = true
		_runners[i].update_from(null, s, 1.0, _time)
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
	RenderLayers.light_dynamic_with_baked_lights(_station, Settings.video("lights") == true)
	Settings.apply_environment(_station)
	for light in _station.find_children("*", "DirectionalLight3D", true, false):
		(light as DirectionalLight3D).shadow_enabled = Settings.video("shadows")
	Events.settings_changed.connect(_on_settings_changed)
	for i in RUNNERS:
		var v := PlayerVisual.new()
		add_child(v)
		v.setup("", false, COLORS[i % COLORS.size()], i)
		v.hide_nameplate()
		_runners.append(v)
	RenderingServer.set_default_clear_color(_clear_color)
	_process(0.0)


func _on_settings_changed(section: String, _key: String, _value: Variant) -> void:
	if section != "video" or not is_inside_tree() or _station == null:
		return
	Settings.apply_environment(_station)
	RenderLayers.light_dynamic_with_baked_lights(_station, Settings.video("lights") == true)
	for light in _station.find_children("*", "DirectionalLight3D", true, false):
		(light as DirectionalLight3D).shadow_enabled = Settings.video("shadows")
