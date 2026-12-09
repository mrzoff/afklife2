class_name OfflineSimulation
extends RefCounted
## Bounded analytical catch-up. Work is proportional to one calculation, not elapsed frames.

const MAX_OFFLINE_SECONDS := 7 * 24 * 60 * 60
const GROWTH_SECONDS_PER_POINT := 1800.0


static func advance(save_data: Dictionary, now_utc: int, max_offline_seconds: int = MAX_OFFLINE_SECONDS) -> Dictionary:
	if save_data.is_empty():
		return {"ok": false, "error": "Cannot simulate an empty save"}
	var normalized := GameSaveData.normalize(save_data)
	if normalized.is_empty():
		return {"ok": false, "error": "Cannot simulate an invalid save"}

	var previous_timestamp := int(normalized.get("last_simulation_utc", now_utc))
	var raw_elapsed := maxi(now_utc - previous_timestamp, 0)
	var allowed_elapsed := mini(raw_elapsed, maxi(max_offline_seconds, 0))
	var simulation: Dictionary = normalized["simulation"]
	var world_age_before := int(simulation.get("world_age_seconds", 0))
	simulation["world_age_seconds"] = world_age_before + allowed_elapsed
	simulation["ecosystem_growth"] = float(simulation.get("ecosystem_growth", 0.0)) + float(allowed_elapsed) / GROWTH_SECONDS_PER_POINT
	normalized["simulation"] = simulation

	# Absolute biological clock from world age keeps session chopping AFK-equivalent.
	var biological_time_before := float(world_age_before) * PlantSimulation.TEST_TIME_SCALE
	var plant_report := PlantSimulation.advance(
		normalized["plants"],
		allowed_elapsed,
		int(normalized["world_seed"]),
		biological_time_before
	)
	normalized["plants"] = plant_report["plants"]
	normalized["last_simulation_utc"] = maxi(previous_timestamp, now_utc)

	save_data.clear()
	save_data.merge(normalized, true)
	return {
		"ok": true,
		"elapsed_seconds": raw_elapsed,
		"simulated_seconds": allowed_elapsed,
		"capped_seconds": raw_elapsed - allowed_elapsed,
		"growth_points_added": float(allowed_elapsed) / GROWTH_SECONDS_PER_POINT,
		"plants_matured": plant_report["matured"],
		"plants_sprouted": plant_report["sprouted"],
		"plant_count": normalized["plants"].size()
	}
