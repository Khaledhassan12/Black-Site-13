extends GutTest
## The device check behind Settings > Game > players in a room you host
## (HostCapCheck, docs/decisions/0007).

const CACHE := "user://host_cap.cfg"


func after_each() -> void:
	for path in [CACHE, CACHE + ".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	Settings.set_value("profile", "host_cap", MatchConfig.DEFAULT_HOST_CAP)


func test_a_combatant_costs_what_the_reference_phone_paid() -> void:
	# The Mi 11X carried 4 combatants at the 18.2 ms host budget and 8 at p95
	# 25.0-27.8 ms (m4.md), so one cost it 1.75-2.4 ms: 2 ms is 4 players.
	assert_eq(HostCapCheck.capacity_for(2.0), 4)
	assert_eq(HostCapCheck.capacity_for(1.0), 8, "half the cost, twice the players")
	assert_eq(HostCapCheck.capacity_for(0.5), 16)
	assert_eq(HostCapCheck.capacity_for(4.0), 2, "twice the cost, half the players")


func test_a_frame_bound_by_something_else_is_not_this_device_s_limit() -> void:
	assert_eq(HostCapCheck.capacity_for(0.0), Protocol.MAX_PEERS)
	assert_eq(HostCapCheck.capacity_for(HostCapCheck.NOISE_MS * 0.5), Protocol.MAX_PEERS,
			"below the noise floor the added characters cost nothing measurable")


func test_the_snapshot_fan_out_prices_the_biggest_rooms() -> void:
	# Every client gets a snapshot of every player every other tick
	# (net/server_session.gd), so the encode term grows with the square of the
	# count: 0.005 ms an entity is 57 players, not 64.
	assert_eq(HostCapCheck.capacity_for(0.0, 0.005), 57)
	assert_eq(HostCapCheck.capacity_for(0.0, 0.02), 29)


func test_the_pick_stands_when_the_device_carries_it() -> void:
	assert_eq(HostCapCheck.sustained(8, 12), 8)
	assert_eq(HostCapCheck.sustained(12, 12), 12)


func test_a_pick_over_the_measurement_lands_on_it_not_on_a_floor() -> void:
	assert_eq(HostCapCheck.sustained(20, 18), 18, "20 becomes 18, not a hard floor")
	assert_eq(HostCapCheck.sustained(64, 4), 4)
	assert_eq(HostCapCheck.sustained(20, 0), MatchConfig.HOST_CAP_MIN, "never below a duel")


func test_one_combatant_s_frame_cost() -> void:
	assert_almost_eq(HostCapCheck.cost_from(16.7, 28.7, 6), 2.0, 0.0001)
	assert_eq(HostCapCheck.cost_from(28.7, 16.7, 6), 0.0, "a faster probe is no cost, not a negative one")
	assert_eq(HostCapCheck.cost_from(16.7, 28.7, 0), 0.0)


func test_a_hotter_phone_does_not_trust_a_cool_measurement() -> void:
	assert_true(HostCapCheck.thermal_allows(0, 0))
	assert_true(HostCapCheck.thermal_allows(0, 1), "light pressure changes nothing")
	assert_false(HostCapCheck.thermal_allows(0, 2), "moderate heat: measure again")
	assert_false(HostCapCheck.thermal_allows(1, 3))
	assert_true(HostCapCheck.thermal_allows(3, 2), "cooling down keeps the number")
	assert_true(HostCapCheck.thermal_allows(-1, 3), "no reading on the platform: no reason to doubt")


func test_the_measurement_is_saved_for_this_device_and_quality() -> void:
	if not Platform.storage_available:
		pending("no writable storage here")
		return
	HostCapCheck.save_cached({"ok": true, "cost_ms": 1.5, "capacity": 11})
	assert_eq(int(HostCapCheck.cached().get("capacity", 0)), 11)
	var cap: Variant = Settings.get_value("video", "fps_cap")
	Settings.set_value("video", "fps_cap", 30 if int(cap) != 30 else 60)
	assert_true(HostCapCheck.cached().is_empty(), "another frame cap is another measurement")
	Settings.set_value("video", "fps_cap", cap)
	assert_eq(int(HostCapCheck.cached().get("capacity", 0)), 11, "the old measurement comes back")


func test_the_count_offered_by_the_setting_includes_the_measured_one() -> void:
	Settings.set_value("profile", "host_cap", 19)
	assert_true(Settings.host_cap_choices().has(19), "a measured 19 is offered, not hidden")
	Settings.set_value("profile", "host_cap", 20)
	assert_false(Settings.host_cap_choices().has(19), "a round number needs no extra entry")


func test_a_run_measures_and_leaves_the_stage_as_it_found_it() -> void:
	var stage := Node3D.new()
	add_child_autofree(stage)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.current = true
	var check := HostCapCheck.new()
	add_child_autofree(check)
	# A capsule body: the test is about the measurement and its clean-up, not
	# about loading six animated characters into a headless run.
	var style := PlayerVisual.style
	PlayerVisual.style = "capsule"
	var result: Dictionary = await check.run(stage)
	PlayerVisual.style = style
	assert_true(result.get("ok", false), "the check ran")
	assert_between(result.capacity, MatchConfig.HOST_CAP_MIN, Protocol.MAX_PEERS)
	assert_eq(int(result.frames), HostCapCheck.SAMPLE_FRAMES)
	await get_tree().process_frame
	assert_eq(stage.get_child_count(), 1, "the probe characters are gone; only the camera is left")


func test_the_settings_screen_builds_on_a_first_run() -> void:
	# The check's row is an action, not a setting: building the screen must not
	# read a config key that does not exist (a first run has no settings file
	# at all, and that error used to print on every menu open).
	var menu := SettingsMenu.new()
	add_child_autofree(menu)
	assert_false(menu.visible)
	assert_true(SettingsMenu.SCHEMA.SETTINGS_TAB_GAME.any(func(r: Array) -> bool: return r[1] == "host_cap_check"),
			"the check has its row under the player count")
