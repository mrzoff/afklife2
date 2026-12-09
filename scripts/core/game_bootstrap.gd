extends Node3D
## Composition root: load state before world generation, then catch up and persist.

var _save_data: Dictionary = {}
var _startup_failed := false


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
			seed_value = int(world.get("world_seed"))
		_save_data = GameSaveData.create_new(seed_value)

	var world_node := get_node_or_null("World")
	if world_node != null:
		world_node.set("world_seed", int(_save_data.get("world_seed", GameSaveData.DEFAULT_WORLD_SEED)))


func _ready() -> void:
	if _startup_failed:
		return
	_advance_and_save("startup")


func _notification(what: int) -> void:
	if _startup_failed or _save_data.is_empty():
		return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		_advance_and_save("pause_or_close")
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_advance_and_save("resume")


func _advance_and_save(reason: String) -> void:
	var now_utc := int(Time.get_unix_time_from_system())
	var report := OfflineSimulation.advance(_save_data, now_utc)
	if not bool(report.get("ok", false)):
		push_error("AFK Island: simulation failed: %s" % report.get("error", "unknown error"))
		return
	if not SaveService.save_game(_save_data):
		push_error("AFK Island: save failed after %s" % reason)
		return
	if int(report.get("simulated_seconds", 0)) > 0:
		print(
			"AFK RETURN: simulated ", report["simulated_seconds"],
			" sec; growth +", snappedf(float(report["growth_points_added"]), 0.01),
			"; capped ", report["capped_seconds"], " sec"
		)
	else:
		print("AFK SAVE: state persisted (", reason, ")")
