class_name OfflineSimulation
extends RefCounted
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
	var ecosystem_report := EcosystemSimulation.advance(normalized, allowed_elapsed, world_age_before)
	if not bool(ecosystem_report.get("ok", false)):
		return ecosystem_report
	simulation["world_age_seconds"] = world_age_before + allowed_elapsed
	simulation["ecosystem_growth"] = float(simulation.get("ecosystem_growth", 0.0)) + float(allowed_elapsed) / GROWTH_SECONDS_PER_POINT
	normalized["simulation"] = simulation
	normalized["last_simulation_utc"] = maxi(previous_timestamp, now_utc)
	save_data.clear()
	save_data.merge(normalized, true)
	return {
		"ok": true,
		"elapsed_seconds": raw_elapsed,
		"simulated_seconds": allowed_elapsed,
		"capped_seconds": raw_elapsed - allowed_elapsed,
		"growth_points_added": float(allowed_elapsed) / GROWTH_SECONDS_PER_POINT,
		"plants_matured": int(ecosystem_report.get("plants_matured", 0)),
		"plants_sprouted": int(ecosystem_report.get("plants_sprouted", 0)),
		"plant_count": normalized["plants"].size(),
		"habitat_cells": normalized["environment"].get("cells", []).size(),
		"environment_steps": int(ecosystem_report.get("environment_steps", 0))
	}
