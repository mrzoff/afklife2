extends SceneTree
## Headless tests for schema validation, durable save/load and bounded UTC catch-up.

const TEST_SAVE_PATH := "user://afk_island_smoke_save.json"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var exit_code := 0
	var state := GameSaveData.create_new(12345, 100000)
	if state.get("schema_version") != GameSaveData.CURRENT_VERSION:
		push_error("SMOKE save schema version mismatch")
		exit_code = 1

	if not SaveService.save_game(state, TEST_SAVE_PATH):
		push_error("SMOKE save write failed")
		quit(1)
		return

	var loaded := SaveService.load_game(TEST_SAVE_PATH)
	if not loaded.get("ok", false) or not loaded.get("found", false):
		push_error("SMOKE save load failed: %s" % loaded.get("error", "not found"))
		quit(1)
		return
	var restored: Dictionary = loaded["data"]
	if int(restored.get("world_seed", 0)) != 12345:
		push_error("SMOKE world seed did not survive save/load")
		exit_code = 1

	var one_hour := OfflineSimulation.advance(restored, 103600)
	if not one_hour.get("ok", false):
		push_error("SMOKE one-hour simulation failed")
		exit_code = 1
	var simulation: Dictionary = restored["simulation"]
	if int(simulation.get("world_age_seconds", 0)) != 3600:
		push_error("SMOKE elapsed time was not applied exactly")
		exit_code = 1
	if absf(float(simulation.get("ecosystem_growth", 0.0)) - 2.0) > 0.0001:
		push_error("SMOKE growth calculation mismatch")
		exit_code = 1

	var checkpoint_before_rollback := int(restored["last_simulation_utc"])
	var backwards := OfflineSimulation.advance(restored, 103000)
	if int(backwards.get("simulated_seconds", -1)) != 0:
		push_error("SMOKE clock rollback must not subtract or add time")
		exit_code = 1
	if int(restored["last_simulation_utc"]) != checkpoint_before_rollback:
		push_error("SMOKE clock rollback moved the UTC checkpoint backwards")
		exit_code = 1
	var clock_recovered := OfflineSimulation.advance(restored, 103600)
	if int(clock_recovered.get("simulated_seconds", -1)) != 0:
		push_error("SMOKE clock recovery double-counted elapsed time")
		exit_code = 1

	var capped_state := GameSaveData.create_new(77, 1000)
	var capped := OfflineSimulation.advance(capped_state, 1000 + 10 * 24 * 60 * 60)
	if int(capped.get("simulated_seconds", 0)) != OfflineSimulation.MAX_OFFLINE_SECONDS:
		push_error("SMOKE offline catch-up cap mismatch")
		exit_code = 1
	if int(capped.get("capped_seconds", 0)) != 3 * 24 * 60 * 60:
		push_error("SMOKE capped duration report mismatch")
		exit_code = 1

	var invalid := {"schema_version": 999, "world_seed": 1}
	if not GameSaveData.normalize(invalid).is_empty():
		push_error("SMOKE unsupported schema was accepted")
		exit_code = 1

	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH + ".bak"))
	print("SMOKE persistence_ok schema save_load utc_catchup cap clock_rollback")
	quit(exit_code)
