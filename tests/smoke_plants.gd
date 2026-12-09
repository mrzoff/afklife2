extends SceneTree
## Deterministic plant lifecycle, production-time spread and schema migration smoke tests.


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures := 0
	if absf(PlantSimulation.TEST_TIME_SCALE - 1.0) > 0.0001:
		push_error("SMOKE production suite requires TEST_TIME_SCALE == 1.0")
		failures += 1

	var initial := PlantSimulation.create_initial_plants(20261209)
	var repeated := PlantSimulation.create_initial_plants(20261209)
	if initial.size() != repeated.size() or initial.size() < 60:
		push_error("SMOKE initial plant population is missing or unstable")
		failures += 1
	if initial.size() > PlantSimulation.MAX_PLANTS:
		push_error("SMOKE initial population exceeds the global cap")
		failures += 1
	for i in initial.size():
		if str(initial[i]["id"]) != str(repeated[i]["id"]):
			push_error("SMOKE plant IDs are not deterministic")
			failures += 1
			break
		if absf(float(initial[i]["x"]) - float(repeated[i]["x"])) > 0.0001:
			push_error("SMOKE plant positions are not deterministic")
			failures += 1
			break
		if absf(float(initial[i]["age_seconds"]) - float(repeated[i]["age_seconds"])) > 0.0001:
			push_error("SMOKE initial plant ages are not deterministic")
			failures += 1
			break

	# Initial placement must stay on dry land and outside the pond shoreline.
	for plant in initial:
		var point := Vector2(float(plant["x"]), float(plant["z"]))
		if not PlantSimulation._is_plantable(point):
			push_error("SMOKE initial plant spawned in water: " + str(plant["id"]))
			failures += 1
			break

	# Legacy saves may contain pond plants; discard them even on a zero-time load pass.
	var legacy_pond_plant := {
		"id": "legacy_pond_plant", "species": "tree",
		"x": PlantSimulation.POND_CENTER.x, "z": PlantSimulation.POND_CENTER.y,
		"age_seconds": 20000.0, "spread_seconds": 0.0, "spread_count": 0
	}
	var cleaned := PlantSimulation.advance([legacy_pond_plant], 0, 20261209)
	if not cleaned["plants"].is_empty():
		push_error("SMOKE legacy pond plant was not removed")
		failures += 1

	# Production early growth window: maturation plus at least one natural sprout.
	var eight_hours := PlantSimulation.advance(initial, 8 * 60 * 60, 20261209)
	if int(eight_hours["matured"]) <= 0:
		push_error("SMOKE eight-hour production run did not mature any plants")
		failures += 1
	if int(eight_hours["sprouted"]) <= 0:
		push_error("SMOKE eight-hour production run did not produce any sprouts")
		failures += 1
	if eight_hours["plants"].size() > PlantSimulation.MAX_PLANTS:
		push_error("SMOKE eight-hour population cap exceeded")
		failures += 1

	# Around the mid→adult transition, shrubs and flowers should still show a mix.
	var balance_window := PlantSimulation.advance(initial, int(5.8 * 3600.0), 20261209)
	var stage_counts := {"shrub": [0, 0, 0], "flower": [0, 0, 0]}
	for plant in balance_window["plants"]:
		var species := str(plant.get("species", ""))
		if stage_counts.has(species):
			var stage := PlantSimulation.growth_stage(species, float(plant.get("age_seconds", 0.0)))
			stage_counts[species][stage] += 1
	for species in ["shrub", "flower"]:
		if stage_counts[species][1] <= 0 or stage_counts[species][2] <= 0:
			push_error("SMOKE production balance window lost stage diversity for " + species)
			failures += 1

	var advanced := PlantSimulation.advance(initial, 24 * 60 * 60, 20261209)
	var repeated_advance := PlantSimulation.advance(initial, 24 * 60 * 60, 20261209)
	if advanced["plants"].size() != repeated_advance["plants"].size():
		push_error("SMOKE offline plant spread is not deterministic")
		failures += 1
	else:
		for i in advanced["plants"].size():
			if str(advanced["plants"][i]["id"]) != str(repeated_advance["plants"][i]["id"]):
				push_error("SMOKE offline plant IDs are not deterministic")
				failures += 1
				break
	for plant in advanced["plants"]:
		var point := Vector2(float(plant["x"]), float(plant["z"]))
		if not PlantSimulation._is_plantable(point):
			push_error("SMOKE spread produced a plant in water: " + str(plant["id"]))
			failures += 1
			break
	if advanced["plants"].size() <= initial.size():
		push_error("SMOKE mature plants did not spread during a full day")
		failures += 1
	if advanced["plants"].size() > PlantSimulation.MAX_PLANTS:
		push_error("SMOKE one-day population cap exceeded")
		failures += 1

	var capped := PlantSimulation.advance(initial, 7 * 24 * 60 * 60, 20261209)
	if capped["plants"].size() > PlantSimulation.MAX_PLANTS:
		push_error("SMOKE seven-day population cap exceeded")
		failures += 1
	var capped_repeat := PlantSimulation.advance(initial, 7 * 24 * 60 * 60, 20261209)
	if capped["plants"].size() != capped_repeat["plants"].size():
		push_error("SMOKE seven-day result is not deterministic")
		failures += 1

	for plant in advanced["plants"]:
		if PlantSimulation.growth_stage(str(plant["species"]), float(plant["age_seconds"])) < 0:
			push_error("SMOKE invalid plant growth stage")
			failures += 1
			break

	var plant_save_path := "user://afk_island_plant_smoke.json"
	var persistent_state := GameSaveData.create_new(20261209, 1000)
	persistent_state["plants"] = advanced["plants"]
	persistent_state["plants_initialized"] = true
	if not SaveService.save_game(persistent_state, plant_save_path):
		push_error("SMOKE plant save failed")
		failures += 1
	else:
		var plant_loaded := SaveService.load_game(plant_save_path)
		if not plant_loaded.get("ok", false) or plant_loaded["data"]["plants"].size() != advanced["plants"].size():
			push_error("SMOKE plant population did not survive save/load")
			failures += 1
	DirAccess.remove_absolute(ProjectSettings.globalize_path(plant_save_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(plant_save_path + ".bak"))

	var legacy := {
		"schema_version": 1,
		"world_seed": 99,
		"created_at_utc": 100,
		"last_simulation_utc": 100,
		"last_save_utc": 100,
		"simulation": {"world_age_seconds": 50, "ecosystem_growth": 1.0}
	}
	var migrated := GameSaveData.normalize(legacy)
	if migrated.is_empty() or int(migrated["schema_version"]) != GameSaveData.CURRENT_VERSION:
		push_error("SMOKE v1 save did not migrate to current schema")
		failures += 1
	if bool(migrated.get("plants_initialized", true)):
		push_error("SMOKE migrated save must initialize its initial plant population")
		failures += 1

	var offline_save := GameSaveData.create_new(20261209, 1000)
	offline_save["plants"] = initial
	offline_save["plants_initialized"] = true
	var report := OfflineSimulation.advance(offline_save, 1000 + 24 * 60 * 60)
	if int(report.get("plants_sprouted", 0)) <= 0:
		push_error("SMOKE offline simulation did not report new plants")
		failures += 1
	if offline_save["plants"].size() != int(report["plant_count"]):
		push_error("SMOKE plant state and report count differ")
		failures += 1
	if int(report["simulated_seconds"]) != 24 * 60 * 60:
		push_error("SMOKE biological clock changed the real-world offline seconds")
		failures += 1

	print(
		"SMOKE plants_initial=", initial.size(),
		" balance_window_shrub=", stage_counts["shrub"],
		" balance_window_flower=", stage_counts["flower"],
		" after_8h=", eight_hours["plants"].size(),
		" after_day=", advanced["plants"].size(),
		" after_week=", capped["plants"].size(),
		" scale=", PlantSimulation.TEST_TIME_SCALE,
		" failures=", failures
	)
	quit(1 if failures > 0 else 0)
