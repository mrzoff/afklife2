extends SceneTree
## AFK invariant: equal elapsed time => equal plant results, regardless of session chopping.


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures := 0
	if absf(PlantSimulation.TEST_TIME_SCALE - 1.0) > 0.0001:
		push_error("SMOKE AFK equivalence requires TEST_TIME_SCALE == 1.0")
		failures += 1
	var seed_value := 20261209
	var initial := PlantSimulation.create_initial_plants(seed_value)

	# Partial-quantum chopping: 1×90m == 3×30m == 90×1m
	# At production scale, 90 minutes crosses one absolute biological hour boundary
	# with a non-zero remainder, so incomplete quanta stay covered.
	var ninety_once := PlantSimulation.advance(initial, 90 * 60, seed_value)
	var ninety_by_30 := _advance_in_chunks(initial, 90 * 60, 30 * 60, seed_value)
	var ninety_by_1 := _advance_in_chunks(initial, 90 * 60, 60, seed_value)
	if not _populations_equal(ninety_once["plants"], ninety_by_30["plants"]):
		push_error("SMOKE AFK 1x90m does not match 3x30m")
		failures += 1
	if not _populations_equal(ninety_once["plants"], ninety_by_1["plants"]):
		push_error("SMOKE AFK 1x90m does not match 90x1m")
		failures += 1
	if failures == 0:
		print("SMOKE AFK_OK 1x90m == 3x30m == 90x1m plants=", ninety_once["plants"].size())

	# 1×24h == 24×1h
	var one_day := PlantSimulation.advance(initial, 24 * 60 * 60, seed_value)
	var chopped_day := _advance_in_chunks(initial, 24 * 60 * 60, 60 * 60, seed_value)
	if not _populations_equal(one_day["plants"], chopped_day["plants"]):
		push_error("SMOKE AFK 1x24h does not match 24x1h")
		failures += 1
	else:
		print("SMOKE AFK_OK 1x24h == 24x1h plants=", one_day["plants"].size())

	# 1×7d == 168×1h
	var one_week := PlantSimulation.advance(initial, 7 * 24 * 60 * 60, seed_value)
	var chopped_week := _advance_in_chunks(initial, 7 * 24 * 60 * 60, 60 * 60, seed_value)
	if not _populations_equal(one_week["plants"], chopped_week["plants"]):
		push_error("SMOKE AFK 1x7d does not match 168x1h")
		failures += 1
	else:
		print("SMOKE AFK_OK 1x7d == 168x1h plants=", one_week["plants"].size())

	# OfflineSimulation mirrors the same invariant.
	var base_utc := 1_700_000_000
	var save_one := GameSaveData.create_new(seed_value, base_utc)
	save_one["plants"] = initial.duplicate(true)
	save_one["plants_initialized"] = true
	var report_one := OfflineSimulation.advance(save_one, base_utc + 24 * 60 * 60)

	var save_many := GameSaveData.create_new(seed_value, base_utc)
	save_many["plants"] = initial.duplicate(true)
	save_many["plants_initialized"] = true
	var cursor := base_utc
	for _i in 24:
		cursor += 60 * 60
		OfflineSimulation.advance(save_many, cursor)

	if not _populations_equal(save_one["plants"], save_many["plants"]):
		push_error("SMOKE AFK offline 1x24h does not match 24x1h sessions")
		failures += 1
	if int(report_one["simulated_seconds"]) != 24 * 60 * 60:
		push_error("SMOKE AFK offline clock drifted")
		failures += 1
	if int(save_one["simulation"]["world_age_seconds"]) != int(save_many["simulation"]["world_age_seconds"]):
		push_error("SMOKE AFK offline world_age mismatch between session styles")
		failures += 1
	print(
		"SMOKE AFK_OK offline 1x24h == 24x1h plants=", save_one["plants"].size(),
		" world_age=", save_one["simulation"]["world_age_seconds"]
	)

	# Mid-development save/load must not lose plants or re-roll spread when elapsed=0.
	var mid_path := "user://afk_afk_equiv_mid.json"
	var mid_save := GameSaveData.create_new(seed_value, base_utc + 100)
	mid_save["plants"] = one_day["plants"]
	mid_save["plants_initialized"] = true
	mid_save["last_simulation_utc"] = base_utc + 100
	if not SaveService.save_game(mid_save, mid_path):
		push_error("SMOKE AFK mid-save write failed")
		failures += 1
	else:
		var loaded := SaveService.load_game(mid_path)
		if not loaded.get("ok", false):
			push_error("SMOKE AFK mid-save load failed")
			failures += 1
		else:
			var data: Dictionary = loaded["data"]
			if not _populations_equal(data["plants"], one_day["plants"]):
				push_error("SMOKE AFK mid-save changed population")
				failures += 1
			var before_count: int = data["plants"].size()
			var noop := OfflineSimulation.advance(data, int(data["last_simulation_utc"]))
			if int(noop["simulated_seconds"]) != 0 or int(noop["plants_sprouted"]) != 0:
				push_error("SMOKE AFK zero-elapsed catch-up mutated plants")
				failures += 1
			if data["plants"].size() != before_count:
				push_error("SMOKE AFK zero-elapsed catch-up changed plant count")
				failures += 1
			print("SMOKE AFK_OK mid-save restore + zero-elapsed noop plants=", before_count)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(mid_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(mid_path + ".bak"))

	# Recomputing the exact same closed interval twice from the same source is stable.
	var again := PlantSimulation.advance(initial, 24 * 60 * 60, seed_value)
	if not _populations_equal(again["plants"], one_day["plants"]):
		push_error("SMOKE AFK repeated identical interval is not stable")
		failures += 1

	# Cap + load bound for long offline.
	if one_week["plants"].size() > PlantSimulation.MAX_PLANTS:
		push_error("SMOKE AFK week exceeded hard cap")
		failures += 1
	var ten_day_save := GameSaveData.create_new(seed_value, base_utc)
	ten_day_save["plants"] = initial.duplicate(true)
	ten_day_save["plants_initialized"] = true
	var ten_day := OfflineSimulation.advance(ten_day_save, base_utc + 10 * 24 * 60 * 60)
	if int(ten_day["simulated_seconds"]) != OfflineSimulation.MAX_OFFLINE_SECONDS:
		push_error("SMOKE AFK 10d offline did not clamp to 7d")
		failures += 1
	if int(ten_day["plant_count"]) > PlantSimulation.MAX_PLANTS:
		push_error("SMOKE AFK clamped week exceeded hard cap")
		failures += 1
	print(
		"SMOKE AFK_OK 10d clamp simulated=", ten_day["simulated_seconds"],
		" plants=", ten_day["plant_count"],
		" week_plants=", one_week["plants"].size()
	)

	print("SMOKE afk_equivalence failures=", failures)
	quit(1 if failures > 0 else 0)


func _advance_in_chunks(source_plants: Array, total_seconds: int, chunk_seconds: int, world_seed: int) -> Dictionary:
	var plants: Array = source_plants.duplicate(true)
	var remaining := total_seconds
	var sprouted := 0
	var matured := 0
	var biological_time_before := 0.0
	while remaining > 0:
		var dt := mini(chunk_seconds, remaining)
		var step := PlantSimulation.advance(plants, dt, world_seed, biological_time_before)
		plants = step["plants"]
		sprouted += int(step["sprouted"])
		matured += int(step["matured"])
		biological_time_before += float(dt) * PlantSimulation.TEST_TIME_SCALE
		remaining -= dt
	return {"plants": plants, "sprouted": sprouted, "matured": matured}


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
