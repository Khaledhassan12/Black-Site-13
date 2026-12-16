extends Node3D
## Renders ui/main_menu/backdrop_still.png: the main menu's first frame, from
## the same camera and with the same characters the live backdrop opens on
## (ui/main_menu/menu_backdrop.gd), with no UI, in the preset a phone runs.
##
##   godot --resolution 1280x720 tools/backdrop_capture/backdrop_capture.tscn -- \
##       [--out ui/main_menu/backdrop_still.png]
##
## It needs a rendering device, so on a machine without a GPU run it on a
## virtual display with software Vulkan (.github/workflows/backdrop-still.yml
## does exactly that and commits the result). Rerun it when the map, the
## lighting or the menu camera changes.

const OUT_DEFAULT := "res://ui/main_menu/backdrop_still.png"
## Frames drawn before the capture: pipelines compile on the first ones.
const WARM_FRAMES := 60

var _frames := 0
var _out := ""
var _camera := Camera3D.new()


func _ready() -> void:
	_out = Platform.get_user_arg("--out")
	if _out.is_empty():
		_out = OUT_DEFAULT
	# The phone's Medium preset, including the phone-only extras: 2x MSAA, no
	# reflection probe, no sun shadows, no effect lights. The live backdrop
	# draws the same way there, so the still and the map match.
	Settings.set_value("video", "quality", "medium")
	Settings.set_value("video", "shadows", false)
	Settings.set_value("video", "msaa", 1)
	Settings.set_value("video", "probe", false)
	Settings.apply_video()
	_camera.fov = MenuBackdrop.CAMERA_FOV
	_camera.current = true
	add_child(_camera)
	_camera.transform = MenuBackdrop.camera_transform(0.0)
	var station := Maps.presentation(Maps.DEFAULT)
	add_child(station)
	RenderLayers.light_dynamic_with_baked_lights(station, false)
	Settings.apply_environment(station)
	for light in station.find_children("*", "DirectionalLight3D", true, false):
		(light as DirectionalLight3D).shadow_enabled = false
	var blobs := BlobShadows.new()
	blobs.floor_at_feet = true
	add_child(blobs)
	var feet := PackedVector3Array()
	for i in MenuBackdrop.RUNNERS:
		var v := PlayerVisual.new()
		add_child(v)
		v.setup("", false, UiStyle.palette.glow[i % UiStyle.palette.glow.size()], i)
		v.hide_nameplate()
		var state := MenuBackdrop.runner_state(i, 0.0)
		v.update_from(null, state, 1.0, 0.0)
		feet.append(state.position)
	blobs.show_at(feet)


func _process(_delta: float) -> void:
	_frames += 1
	if _frames < WARM_FRAMES:
		return
	var img: Image = get_viewport().get_texture().get_image()
	if img == null:
		push_error("no image: the viewport has no rendering device")
		get_tree().quit(1)
		return
	var err := img.save_png(_out)
	print("BACKDROP_STILL %s %dx%d %s" % [_out, img.get_width(), img.get_height(), error_string(err)])
	get_tree().quit(0 if err == OK else 1)
