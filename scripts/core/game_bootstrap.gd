extends Node3D
## Loads, catches up and persists authoritative state before child world nodes build visuals.

var _save_data: Dictionary = {}
var _startup_failed := false
var _startup_report: Dictionary = {}
var _autosave_accumulator := 0.0
const AUTOSAVE_INTERVAL_SECONDS := 60.0


func _enter_tree() -> void:
	var load_result := SaveService.load_game()
	if not bool(load_result.get("ok", false)):
		_startup_failed = true
		push_error("AFK Island: save was not loaded; original file was left untouched. %s" % load_result.get("error", "unknown error"))
		return

	if bool(load_result.get("found", false)):
		_save_data = load_result["data"]
	else:
		var seed_value := GameSaveData.DEFAULT_WORLD_SEED
		var world := get_node_or_null("World")
		if world != null:
			var configured_seed: Variant = world.get("world_seed")
			if typeof(configured_seed) == TYPE_INT:
				seed_value = configured_seed
		_save_data = GameSaveData.create_new(seed_value)

	if not bool(_save_data.get("plants_initialized", false)):
		_save_data["plants"] = PlantSimulation.create_initial_plants(int(_save_data["world_seed"]))
		_save_data["plants_initialized"] = true

	_startup_report = OfflineSimulation.advance(_save_data, int(Time.get_unix_time_from_system()))
	if not bool(_startup_report.get("ok", false)):
		_startup_failed = true
		push_error("AFK Island: startup simulation failed")
		return
	if not SaveService.save_game(_save_data):
		_startup_failed = true
		push_error("AFK Island: startup save failed")
		return

	var world_node := get_node_or_null("World")
	if world_node != null:
		world_node.set("world_seed", int(_save_data.get("world_seed", GameSaveData.DEFAULT_WORLD_SEED)))
		world_node.set("plant_state", _save_data["plants"])


func _process(delta: float) -> void:
	if _startup_failed or _save_data.is_empty():
		return
	_autosave_accumulator += delta
	if _autosave_accumulator >= AUTOSAVE_INTERVAL_SECONDS:
		_autosave_accumulator = fmod(_autosave_accumulator, AUTOSAVE_INTERVAL_SECONDS)
		_advance_and_save("autosave")


func _ready() -> void:
	if _startup_failed:
		return
	_log_report(_startup_report, "startup")


func _notification(what: int) -> void:
	if _startup_failed or _save_data.is_empty():
		return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		_advance_and_save("pause_or_close")
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_advance_and_save("resume")


func _advance_and_save(reason: String) -> void:
	var report := OfflineSimulation.advance(_save_data, int(Time.get_unix_time_from_system()))
	if not bool(report.get("ok", false)):
		push_error("AFK Island: simulation failed")
		return
	if not SaveService.save_game(_save_data):
		push_error("AFK Island: save failed after %s" % reason)
		return
	var world_node := get_node_or_null("World")
	if world_node != null and world_node.has_method("refresh_vegetation"):
		if int(report.get("plants_matured", 0)) > 0 or int(report.get("plants_sprouted", 0)) > 0:
			world_node.call("refresh_vegetation", _save_data["plants"])
	_log_report(report, reason)


func _log_report(report: Dictionary, reason: String) -> void:
	if reason == "autosave":
		if int(report.get("plants_matured", 0)) > 0 or int(report.get("plants_sprouted", 0)) > 0:
			print("ECOSYSTEM: plants ", report.get("plant_count", 0), "; matured +", report.get("plants_matured", 0), "; sprouted +", report.get("plants_sprouted", 0), "; soil cells ", report.get("habitat_cells", 0), "; soil steps ", report.get("environment_steps", 0))
		return
	if int(report.get("simulated_seconds", 0)) > 0:
		print(
			"AFK RETURN: simulated ", report["simulated_seconds"],
			" sec; plants ", report.get("plant_count", 0),
			"; matured +", report.get("plants_matured", 0),
			"; sprouted +", report.get("plants_sprouted", 0),
			"; growth +", snappedf(float(report["growth_points_added"]), 0.01),
			"; capped ", report["capped_seconds"], " sec"
		)
	else:
		print("AFK SAVE: state persisted (", reason, ")")
