extends SceneTree
## Integrated Stage 3A-3D acceptance suite.

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var failures := 0
	var seed_value := 20261209
	var land := Vector2(8.0, 5.0)
	if not HabitatModel.is_plantable(land):
		push_error("STAGE3 dry land rejected")
		failures += 1
	if HabitatModel.classify(Vector2(-4.5, 2.5)) != "water":
		push_error("STAGE3 pond center not classified as water")
		failures += 1
	if HabitatModel.classify(Vector2(-0.8, 2.5)) != "shore":
		push_error("STAGE3 shoreline buffer not classified as shore")
		failures += 1
	if HabitatModel.is_plantable(Vector2(100.0, 100.0)):
		push_error("STAGE3 out-of-bounds position accepted")
		failures += 1

	var initial := PlantSimulation.create_initial_plants(seed_value)
	if initial.size() < 50:
		push_error("STAGE3 initial vegetation population unexpectedly low")
		failures += 1
	for plant in initial:
		if not HabitatModel.is_plantable(Vector2(float(plant["x"]), float(plant["z"]))):
			push_error("STAGE3 initial plant outside valid dry land: " + str(plant["id"]))
			failures += 1
			break

	var base_utc := 1700000000
	var one_day := _new_save(seed_value, base_utc, initial)
	var day_report := OfflineSimulation.advance(one_day, base_utc + 86400)
	if not day_report.get("ok", false) or one_day["environment"].get("cells", []).is_empty():
		push_error("STAGE3 integrated one-day simulation failed")
		failures += 1
	if one_day["plants"].size() <= initial.size():
		push_error("STAGE3 one-day environment stalled natural spread")
		failures += 1

	var chopped_day := _new_save(seed_value, base_utc, initial)
	for hour in 24:
		OfflineSimulation.advance(chopped_day, base_utc + (hour + 1) * 3600)
	if not _states_equal(one_day, chopped_day):
		push_error("STAGE3 1x24h differs from 24x1h")
		failures += 1

	var one_week := _new_save(seed_value, base_utc, initial)
	var week_report := OfflineSimulation.advance(one_week, base_utc + 7 * 86400)
	var chopped_week := _new_save(seed_value, base_utc, initial)
	for hour in 168:
		OfflineSimulation.advance(chopped_week, base_utc + (hour + 1) * 3600)
	if not _states_equal(one_week, chopped_week):
		push_error("STAGE3 1x7d differs from 168x1h")
		failures += 1
	if int(week_report.get("plant_count", 0)) > PlantSimulation.MAX_PLANTS:
		push_error("STAGE3 week exceeded plant cap")
		failures += 1
	for plant in one_week["plants"]:
		if not HabitatModel.is_plantable(Vector2(float(plant["x"]), float(plant["z"]))):
			push_error("STAGE3 spread produced a plant outside valid habitat")
			failures += 1
			break

	var chopped_partial := _new_save(seed_value, base_utc, initial)
	OfflineSimulation.advance(chopped_partial, base_utc + 90 * 60)
	var partial_path := "user://stage3_partial_smoke.json"
	if not SaveService.save_game(chopped_partial, partial_path):
		push_error("STAGE3 partial checkpoint save failed")
		failures += 1
	else:
		var partial_loaded := SaveService.load_game(partial_path)
		if not partial_loaded.get("ok", false):
			push_error("STAGE3 partial checkpoint load failed")
			failures += 1
		else:
			var restored: Dictionary = partial_loaded["data"]
			OfflineSimulation.advance(restored, base_utc + 86400)
			if not _states_equal(restored, one_day):
				push_error("STAGE3 save/load time chopping changed ecosystem result")
				failures += 1
	DirAccess.remove_absolute(ProjectSettings.globalize_path(partial_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(partial_path + ".bak"))

	var v2 := {
		"schema_version": 2,
		"world_seed": seed_value,
		"created_at_utc": base_utc,
		"last_simulation_utc": base_utc,
		"last_save_utc": base_utc,
		"plants_initialized": true,
		"plants": initial.duplicate(true),
		"simulation": {"world_age_seconds": 0, "ecosystem_growth": 0.0}
	}
	var invalid_water_plant := {"id": "legacy_water_plant", "species": "tree", "x": -4.5, "z": 2.5, "age_seconds": 1000.0, "spread_seconds": 0.0, "spread_count": 0}
	v2["plants"].append(invalid_water_plant)
	var migrated := GameSaveData.normalize(v2)
	if migrated.is_empty() or int(migrated["schema_version"]) != 3:
		push_error("STAGE3 v2 migration failed")
		failures += 1
	elif migrated["plants"].size() != initial.size() or migrated["environment"].get("cells", []).is_empty():
		push_error("STAGE3 migration retained invalid plants or lost valid state")
		failures += 1

	var roundtrip_path := "user://stage3_ecosystem_smoke.json"
	if not SaveService.save_game(one_day, roundtrip_path):
		push_error("STAGE3 save failed")
		failures += 1
	else:
		var loaded := SaveService.load_game(roundtrip_path)
		if not loaded.get("ok", false) or not _states_equal(one_day, loaded.get("data", {})):
			push_error("STAGE3 save/load round-trip changed ecosystem state")
			failures += 1
	DirAccess.remove_absolute(ProjectSettings.globalize_path(roundtrip_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(roundtrip_path + ".bak"))

	var capped := _new_save(seed_value, base_utc, initial)
	var cap_report := OfflineSimulation.advance(capped, base_utc + 10 * 86400)
	if int(cap_report.get("simulated_seconds", 0)) != OfflineSimulation.MAX_OFFLINE_SECONDS:
		push_error("STAGE3 seven-day offline cap changed")
		failures += 1

	if failures == 0:
		print("STAGE3 PASS habitat_cells=", HabitatModel.valid_cell_ids().size(),
			" plants_initial=", initial.size(),
			" plants_day=", one_day["plants"].size(),
			" plants_week=", one_week["plants"].size(),
			" environment_steps_week=", week_report.get("environment_steps", 0))
	else:
		push_error("STAGE3 FAIL count=" + str(failures))
	quit(1 if failures > 0 else 0)

func _new_save(seed_value: int, base_utc: int, plants: Array) -> Dictionary:
	var data := GameSaveData.create_new(seed_value, base_utc)
	data["plants"] = plants.duplicate(true)
	data["plants_initialized"] = true
	return data

func _states_equal(a: Dictionary, b: Dictionary) -> bool:
	if a.is_empty() or b.is_empty():
		return false
	if not _plants_equal(a.get("plants", []), b.get("plants", [])):
		return false
	var env_a: Dictionary = a.get("environment", {})
	var env_b: Dictionary = b.get("environment", {})
	if int(env_a.get("last_step", -1)) != int(env_b.get("last_step", -2)):
		return false
	var cells_a: Array = env_a.get("cells", [])
	var cells_b: Array = env_b.get("cells", [])
	if cells_a.size() != cells_b.size():
		return false
	for i in cells_a.size():
		if str(cells_a[i].get("id", "")) != str(cells_b[i].get("id", "")):
			return false
		if absf(float(cells_a[i]["moisture"]) - float(cells_b[i]["moisture"])) > 0.000001:
			return false
		if absf(float(cells_a[i]["fertility"]) - float(cells_b[i]["fertility"])) > 0.000001:
			return false
	return true

func _plants_equal(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		for key in ["id", "species", "spread_count"]:
			if str(a[i].get(key, "")) != str(b[i].get(key, "")):
				return false
		for key in ["x", "z", "age_seconds", "spread_seconds"]:
			if absf(float(a[i].get(key, 0.0)) - float(b[i].get(key, 0.0))) > 0.000001:
				return false
	return true
