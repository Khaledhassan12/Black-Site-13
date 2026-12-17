@tool
extends EditorPlugin
## When the BLACKSITE13_BAKE environment variable names a scene, open it, bake
## its LightmapGI with the editor's own "Bake Lightmaps" action, save and
## quit. LightmapGI has no scripting API for baking, so this presses the
## editor button. Does nothing in normal editor sessions.

## How long to give the editor to finish its own background work before the
## bake starts, and again before the scene is saved and the editor quits.
const IDLE_TIMEOUT := 300.0

var _scene: String = ""


func _enter_tree() -> void:
	_scene = OS.get_environment("BLACKSITE13_BAKE")
	if _scene.is_empty():
		return
	_bake.call_deferred()


func _bake() -> void:
	await get_tree().create_timer(2.0).timeout
	EditorInterface.open_scene_from_path(_scene)
	# The editor restores the last session's scenes too, and may switch to
	# one of them after ours opens: wait until ours has stayed current.
	var root := EditorInterface.get_edited_scene_root()
	var stable := 0
	for i in 60:
		await get_tree().create_timer(1.0).timeout
		root = EditorInterface.get_edited_scene_root()
		if root != null and root.scene_file_path == _scene:
			stable += 1
			if stable >= 5:
				break
		else:
			stable = 0
			EditorInterface.open_scene_from_path(_scene)
	if stable < 5:
		_finish("could not open %s" % _scene, 1)
		return
	var lightmaps := root.find_children("*", "LightmapGI", true, false)
	if lightmaps.is_empty():
		_finish("no LightmapGI in %s" % _scene, 1)
		return
	EditorInterface.edit_node(lightmaps[0])
	await get_tree().create_timer(1.0).timeout
	var button := _find_button(EditorInterface.get_base_control(), "Bake Lightmaps")
	if button == null:
		_finish("Bake Lightmaps button not found", 1)
		return
	var lm: LightmapGI = lightmaps[0]
	# A rebake updates the existing data in place: watch its file instead.
	var data_path := _scene.get_basename() + ".lmbake"
	if lm.light_data == null:
		# A first bake would ask where to save the data: give it a file.
		ResourceSaver.save(LightmapGIData.new(), data_path)
		lm.light_data = load(data_path)
	var before := FileAccess.get_modified_time(data_path) if FileAccess.file_exists(data_path) else 0
	# A fresh checkout has no .godot/scene_groups_cache.cfg, so the editor's
	# first scan rebuilds it afterwards, one progress step per scene in the
	# project. Godot's progress dialog runs the main loop from inside its own
	# task bookkeeping, so a rebuild that lands during the bake re-enters it,
	# opens a second task under the same name and leaves its task list
	# corrupted: the bake completes, then the editor dies on the way out with
	# signal 11 (spire, run 49803850911). The bake therefore only starts once
	# the editor has no progress work left to run.
	await _wait_until_idle()
	if EditorInterface.get_edited_scene_root() != root:
		_finish("%s is no longer the edited scene" % _scene, 1)
		return
	button.pressed.emit()
	var waited := 0.0
	while FileAccess.get_modified_time(data_path) == before and waited < 900.0:
		await get_tree().create_timer(1.0).timeout
		waited += 1.0
	if FileAccess.get_modified_time(data_path) == before:
		_finish("bake timed out", 1)
		return
	# The new lightmap file starts a rescan of its own; let the editor finish
	# that before the scene is saved and the editor quits, so nothing is left
	# half-done at shutdown.
	await _wait_until_idle()
	EditorInterface.save_scene()
	await _wait_until_idle()
	_finish("baked %s in %.0f s" % [_scene, waited], 0)


## Waits until the editor's file system has stopped scanning and no progress
## task is on screen: the two things whose own work can otherwise land inside
## the bake's progress task.
func _wait_until_idle() -> void:
	var fs := EditorInterface.get_resource_filesystem()
	var waited := 0.0
	while waited < IDLE_TIMEOUT:
		await get_tree().create_timer(1.0).timeout
		waited += 1.0
		if not fs.is_scanning() and not _progress_showing():
			return
	print("BAKE: the editor was still busy after %.0f s" % IDLE_TIMEOUT)


## Whether the editor has a progress task on screen. ProgressDialog is not a
## scripting class, so it is found by its class name rather than by name.
func _progress_showing() -> bool:
	var dialog := _find_class(get_tree().root, "ProgressDialog")
	return dialog != null and (dialog as CanvasItem).is_visible_in_tree()


func _find_class(node: Node, type_name: String) -> Node:
	if node.get_class() == type_name:
		return node
	for child in node.get_children():
		var found := _find_class(child, type_name)
		if found != null:
			return found
	return null


func _find_button(node: Node, text: String) -> Button:
	if node is Button and (node as Button).text == text:
		return node
	for child in node.get_children():
		var found := _find_button(child, text)
		if found != null:
			return found
	return null


func _finish(message: String, code: int) -> void:
	print("BAKE: " + message)
	get_tree().quit(code)
