class_name HostCapCheck
extends Node
## What this device carries as a host: measures the frame cost one more
## combatant adds and turns it into a player count (docs/decisions/0007).
##
## The method is the one behind the numbers in docs/perf/m4.md and
## docs/perf/host-caps.md: a combatant's animation is posed on the main thread
## every frame, its snapshot is encoded every other tick, and the result is
## priced against the frame budget. The menu's 3D backdrop is the stage: probe
## characters join it for a second and leave again, so the measurement is a
## real frame on this device rather than a synthetic load.
##
## The count is anchored to the one device whose host cap was measured. The
## Mi 11X carried 4 combatants at the 18.2 ms host budget and 8 at p95
## 25.0-27.8 ms (m4.md), so the four extra ones cost it 1.75-2.4 ms each;
## REFERENCE_COST_MS is the middle of that, and the combatant budget is what
## four of them took. A device whose combatant costs half as much carries
## twice as many.
##
## `run()` is a coroutine: `var result := await check.run(stage)`.

## A Node3D the probe characters can join (the main menu's backdrop does).
const STAGE_GROUP := "host_cap_stage"
## Characters added for the probe. Six is enough to measure a per-combatant
## cost well above frame-to-frame noise on a phone, and few enough to load and
## animate in well under a second.
const PROBE_CHARACTERS := 6
## Frames dropped after the probe characters appear: their pipelines compile
## and their skeletons settle on the first frames.
const WARMUP_FRAMES := 10
## Frames measured in each phase. Uncapped, a phone frame is 8-20 ms, so 45
## frames is most of a second per phase.
const SAMPLE_FRAMES := 45
## The Mi 11X's measured host cap and what one combatant cost it (m4.md).
const REFERENCE_CAP := 4
const REFERENCE_COST_MS := 2.0
## Below this the added characters cost nothing the frame can see (the frame
## is bound by something else), so this device is not the limit.
const NOISE_MS := 0.15
## The saved measurement, one per device and quality setting.
const CACHE_PATH := "user://host_cap.cfg"
## PowerManager.THERMAL_STATUS_MODERATE: hotter than this than when the
## measurement was taken, and the number it produced is out of date.
const THERMAL_WARM := 2

var _probes: Array[PlayerVisual] = []
var _states: Array[PlayerSimState] = []
var _origins: Array[Vector3] = []
var _time: float = 0.0
var _cancelled: bool = false


## Stops a running check: the settings screen closes, so nothing is left to
## show a result to. The probe characters and the frame cap are still put
## back.
func cancel() -> void:
	_cancelled = true


## Measures the device with the probe characters on `stage`; returns
## {ok, reason?, capacity, cost_ms, encode_ms, idle_ms, probe_ms, idle_p95,
## probe_p95, frames}. `ok` false means the check could not run here, and the
## player's own choice stands.
func run(stage: Node3D) -> Dictionary:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if stage == null or camera == null or not stage.is_inside_tree():
		return {"ok": false, "reason": "no stage"}
	# The menu caps frames at 30 on a phone and vsync caps them at the
	# display's rate; both hide the work a frame does. Uncapped, a frame takes
	# as long as its work takes, which is what the perf notes measure.
	var previous_fps := Engine.max_fps
	var vsync := DisplayServer.get_name() != "headless"
	var previous_vsync := DisplayServer.window_get_vsync_mode() if vsync else DisplayServer.VSYNC_ENABLED
	Engine.max_fps = 0
	if vsync:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _wait(3)
	var idle := await _sample()
	var loaded := FrameStats.new(SAMPLE_FRAMES)
	if not _cancelled:
		_spawn(stage, camera)
		await _wait(WARMUP_FRAMES)
		if not _cancelled:
			loaded = await _sample()
	_clear()
	Engine.max_fps = previous_fps
	if vsync:
		DisplayServer.window_set_vsync_mode(previous_vsync)
	if _cancelled:
		return {"ok": false, "reason": "cancelled"}
	var encode_ms := _encode_cost()
	var cost := cost_from(idle.percentile(50.0), loaded.percentile(50.0), PROBE_CHARACTERS)
	var result := {
		"ok": true,
		"capacity": capacity_for(cost, encode_ms),
		"cost_ms": cost,
		"encode_ms": encode_ms,
		"idle_ms": idle.percentile(50.0),
		"probe_ms": loaded.percentile(50.0),
		"idle_p95": idle.percentile(95.0),
		"probe_p95": loaded.percentile(95.0),
		"frames": SAMPLE_FRAMES,
	}
	Platform.perf_log("HOST_CAP_CHECK cost_ms=%.2f encode_ms=%.3f idle_p50=%.2f probe_p50=%.2f idle_p95=%.2f probe_p95=%.2f capacity=%d device=%s" % [
			cost, encode_ms, result.idle_ms, result.probe_ms, result.idle_p95, result.probe_p95,
			result.capacity, Platform.device_model()])
	Log.i("perf", "host cap: %d players on this device (a combatant costs %.2f ms)" % [result.capacity, cost])
	return result


## The player count this device carries: the largest one whose combatants fit
## the budget four Mi 11X combatants took. `frame_cost_ms` is what one
## combatant adds to a frame, `encode_ms` what encoding one entity costs (the
## host sends every client a snapshot of every player every other tick, so
## that term grows with the square of the count).
static func capacity_for(frame_cost_ms: float, encode_ms: float = 0.0) -> int:
	var per_frame := frame_cost_ms if frame_cost_ms >= NOISE_MS else 0.0
	var budget := REFERENCE_CAP * REFERENCE_COST_MS
	for n in range(Protocol.MAX_PEERS, MatchConfig.HOST_CAP_MIN - 1, -1):
		var others := maxi(n - 1, 0)
		var encode := float(others * others) * encode_ms / ServerSession.SNAPSHOT_INTERVAL
		if n * per_frame + encode <= budget:
			return n
	return MatchConfig.HOST_CAP_MIN


## The number the setting takes: the player's pick when the device carries it,
## else the measured count. Never a floor of its own, so a device that sits
## just under the pick lands just under it.
static func sustained(pick: int, capacity: int) -> int:
	return clampi(mini(pick, capacity), MatchConfig.HOST_CAP_MIN, Protocol.MAX_PEERS)


## What one combatant adds to a frame: the probe frames minus the frames
## without it, per character.
static func cost_from(idle_ms: float, probe_ms: float, count: int) -> float:
	if count <= 0:
		return 0.0
	return maxf(probe_ms - idle_ms, 0.0) / count


## Whether a saved measurement still describes this phone: same device, same
## quality preset and frame cap (the budget the count was measured against),
## and no hotter now than it was then. Heat is what turns a 16 into an 8, and
## a number measured on a cool phone must not outlive the cool phone.
static func cached() -> Dictionary:
	var cfg := ConfigFile.new()
	var text := AtomicFile.read_text(CACHE_PATH, func(t: String) -> bool:
		return ConfigFile.new().parse(t) == OK)
	if text.is_empty() or cfg.parse(text) != OK:
		return {}
	var device: String = cfg.get_value("measured", "device", "")
	var settings: String = cfg.get_value("measured", "settings", "")
	if device != Platform.device_model() or settings != settings_key():
		return {}
	var thermal: int = cfg.get_value("measured", "thermal", -1)
	if not thermal_allows(thermal, Platform.thermal_status()):
		return {}
	var capacity: int = cfg.get_value("measured", "capacity", 0)
	if capacity < MatchConfig.HOST_CAP_MIN:
		return {}
	return {"capacity": clampi(capacity, MatchConfig.HOST_CAP_MIN, Protocol.MAX_PEERS),
			"cost_ms": float(cfg.get_value("measured", "cost_ms", 0.0)),
			"at": float(cfg.get_value("measured", "at", 0.0))}


## Saves a measurement for this device, so a later visit to the setting can
## show it without measuring again.
static func save_cached(result: Dictionary) -> void:
	if not result.get("ok", false) or not Platform.storage_available:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("measured", "device", Platform.device_model())
	cfg.set_value("measured", "settings", settings_key())
	cfg.set_value("measured", "thermal", Platform.thermal_status())
	cfg.set_value("measured", "cost_ms", float(result.get("cost_ms", 0.0)))
	cfg.set_value("measured", "capacity", int(result.get("capacity", 0)))
	cfg.set_value("measured", "at", Time.get_unix_time_from_system())
	AtomicFile.write_text(CACHE_PATH, cfg.encode_to_text())


## The video settings a measurement depends on: another preset, frame cap or
## render scale changes what a frame costs, so the count has to be measured
## again.
static func settings_key() -> String:
	# The settings as the player set them, not the governor's step-downs: a
	# step-down lasts one session and must not throw the measurement away.
	return "%s|%d|%.2f|%s" % [str(Settings.get_value("video", "quality")),
			int(Settings.get_value("video", "fps_cap")), float(Settings.get_value("video", "render_scale")),
			str(Settings.get_value("video", "shadows"))]


## A measurement taken at `stored` still holds at `now` (both
## PowerManager.THERMAL_STATUS_*; -1 where the platform can't say).
static func thermal_allows(stored: int, now: int) -> bool:
	if stored < 0 or now < 0:
		return true  # unknown either side: nothing says the phone got hotter
	return now < THERMAL_WARM or now <= stored


func _process(delta: float) -> void:
	if _probes.is_empty():
		return
	_time += delta
	for i in _probes.size():
		var state := _states[i]
		var t := _time * 5.0 + float(i) * 1.3
		state.position = _origins[i] + Vector3(sin(t) * 0.4, 0.0, cos(t) * 0.25)
		state.velocity = Vector3(cos(t) * 2.0, 0.0, -sin(t) * 1.25)
		state.yaw = atan2(state.velocity.x, state.velocity.z) + PI
		_probes[i].update_from(null, state, 1.0, _time)


## `frames` idle frames.
func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


## Frame times of `SAMPLE_FRAMES` frames, in milliseconds.
func _sample() -> FrameStats:
	var stats := FrameStats.new(SAMPLE_FRAMES)
	for i in SAMPLE_FRAMES:
		await get_tree().process_frame
		stats.add(get_process_delta_time() * 1000.0)
	return stats


## Puts `PROBE_CHARACTERS` running characters in front of `camera`, on the
## stage (their world positions are the stage's, so `update_from` moves them).
func _spawn(stage: Node3D, camera: Camera3D) -> void:
	var xf := camera.global_transform
	var centre_world := xf.origin + xf.basis * Vector3(0.0, -1.2, -8.0)
	var right_world := xf.basis.x.normalized()
	var centre := stage.to_local(centre_world)
	var right := (stage.global_basis.inverse() * right_world).normalized()
	set_process(true)
	for i in PROBE_CHARACTERS:
		var v := PlayerVisual.new()
		stage.add_child(v)
		v.setup("", false, PlayerVisual.PALETTE[1 + i % (PlayerVisual.PALETTE.size() - 1)], i)
		v.hide_nameplate()
		var state := PlayerSimState.new()
		state.alive = true
		state.move_state = PlayerSimState.Move.GROUND
		state.weapons = PackedInt32Array([Weapons.PULSE, Weapons.PISTOL])
		state.weapon_slot = 0
		var origin := centre + right * ((float(i) - (PROBE_CHARACTERS - 1) * 0.5) * 1.4)
		state.position = origin
		_probes.append(v)
		_states.append(state)
		_origins.append(origin)


## Removes the probe characters and stops driving them.
func _clear() -> void:
	set_process(false)
	for v in _probes:
		v.queue_free()
	_probes.clear()
	_states.clear()
	_origins.clear()
	_time = 0.0


## What encoding one entity costs, in milliseconds: one snapshot of the probe
## roster, encoded as the host encodes it (net/snapshot.gd). The best of three
## runs, so a scheduler hiccup doesn't become the number.
func _encode_cost() -> float:
	var snapshot := Snapshot.new()
	snapshot.entities = {}
	for i in PROBE_CHARACTERS:
		var e := NetEntity.new()
		e.id = i + 1
		e.px = 1000 * i
		e.py = 60
		e.pz = -400 * i
		e.yaw = 64 * i
		e.flags = NetEntity.FLAG_ALIVE
		e.move_stance = PlayerSimState.Move.GROUND
		e.shield = 100
		e.health = 100
		snapshot.entities[e.id] = e
	snapshot.owner_state = PlayerSimState.new()
	var events: Array[PackedByteArray] = []
	var best := INF
	for r in 3:
		var t0 := Time.get_ticks_usec()
		snapshot.encode({}, events)
		best = minf(best, (Time.get_ticks_usec() - t0) / 1000.0)
	return best / PROBE_CHARACTERS
