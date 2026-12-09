extends SceneTree
## AFK chop with real save/load between intervals must match a single continuous catch-up.


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures := 0
	if absf(PlantSimulation.TEST_TIME_SCALE - 1.0) > 0.0001:
		push_error("SMOKE session-persist requires TEST_TIME_SCALE == 1.0")
		failures += 1
	var seed_value := 20261209
	var initial := PlantSimulation.create_initial_plants(seed_value)
	var base_utc := 1_800_000_000
	var total_seconds := 90 * 60
	var path_a := "user://afk_session_persist_a.json"
	var path_b := "user://afk_session_persist_b.json"

	# Continuous baseline: one offline catch-up covering 90 minutes.
	var continuous := GameSaveData.create_new(seed_value, base_utc)
	continuous["plants"] = initial.duplicate(true)
	continuous["plants_initialized"] = true
	var continuous_report := OfflineSimulation.advance(continuous, base_utc + total_seconds)
	if not bool(continuous_report.get("ok", false)):
		push_error("SMOKE session-persist continuous catch-up failed")
		failures += 1

	# 3 × 30 minutes with save/load between sessions.
	var session_30 := GameSaveData.create_new(seed_value, base_utc)
	session_30["plants"] = initial.duplicate(true)
	session_30["plants_initialized"] = true
	var cursor := base_utc
	for _i in 3:
		cursor += 30 * 60
		var report_30 := OfflineSimulation.advance(session_30, cursor)
		if not bool(report_30.get("ok", false)):
			push_error("SMOKE session-persist 30m advance failed")
			failures += 1
			break
		if not SaveService.save_game(session_30, path_a):
			push_error("SMOKE session-persist 30m save failed")
			failures += 1
			break
		var loaded_30 := SaveService.load_game(path_a)
		if not loaded_30.get("ok", false):
			push_error("SMOKE session-persist 30m load failed")
			failures += 1
			break
		session_30 = loaded_30["data"]

	# 90 × 1 minute with save/load between sessions.
	var session_1 := GameSaveData.create_new(seed_value, base_utc)
	session_1["plants"] = initial.duplicate(true)
	session_1["plants_initialized"] = true
	cursor = base_utc
	for _i in 90:
		cursor += 60
		var report_1 := OfflineSimulation.advance(session_1, cursor)
		if not bool(report_1.get("ok", false)):
			push_error("SMOKE session-persist 1m advance failed")
			failures += 1
			break
		if not SaveService.save_game(session_1, path_b):
			push_error("SMOKE session-persist 1m save failed")
			failures += 1
			break
		var loaded_1 := SaveService.load_game(path_b)
		if not loaded_1.get("ok", false):
			push_error("SMOKE session-persist 1m load failed")
			failures += 1
			break
		session_1 = loaded_1["data"]

	if not _populations_equal(continuous["plants"], session_30["plants"]):
		push_error("SMOKE session-persist continuous != 3x30m with save/load")
		failures += 1
	if not _populations_equal(continuous["plants"], session_1["plants"]):
		push_error("SMOKE session-persist continuous != 90x1m with save/load")
		failures += 1
	if int(continuous["simulation"]["world_age_seconds"]) != int(session_30["simulation"]["world_age_seconds"]):
		push_error("SMOKE session-persist world_age mismatch for 30m path")
		failures += 1
	if int(continuous["simulation"]["world_age_seconds"]) != int(session_1["simulation"]["world_age_seconds"]):
		push_error("SMOKE session-persist world_age mismatch for 1m path")
		failures += 1

	DirAccess.remove_absolute(ProjectSettings.globalize_path(path_a))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path_a + ".bak"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path_b))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path_b + ".bak"))

	print(
		"SMOKE session_persist plants=", continuous["plants"].size(),
		" world_age=", continuous["simulation"]["world_age_seconds"],
		" failures=", failures
	)
	quit(1 if failures > 0 else 0)


func _populations_equal(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if str(a[i].get("id", "")) != str(b[i].get("id", "")):
			return false
		if str(a[i].get("species", "")) != str(b[i].get("species", "")):
			return false
		if absf(float(a[i].get("x", 0.0)) - float(b[i].get("x", 0.0))) > 0.0001:
			return false
		if absf(float(a[i].get("z", 0.0)) - float(b[i].get("z", 0.0))) > 0.0001:
			return false
		if absf(float(a[i].get("age_seconds", 0.0)) - float(b[i].get("age_seconds", 0.0))) > 0.0001:
			return false
		if absf(float(a[i].get("spread_seconds", 0.0)) - float(b[i].get("spread_seconds", 0.0))) > 0.0001:
			return false
		if int(a[i].get("spread_count", 0)) != int(b[i].get("spread_count", 0)):
			return false
	return true
