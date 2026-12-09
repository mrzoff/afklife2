class_name GameSaveData
extends RefCounted
## Versioned, serializable authoritative state. Visual nodes are never stored here.

const CURRENT_VERSION := 1
const DEFAULT_WORLD_SEED := 20261209


static func create_new(world_seed: int = DEFAULT_WORLD_SEED, now_utc: int = -1) -> Dictionary:
	var timestamp := now_utc if now_utc >= 0 else int(Time.get_unix_time_from_system())
	return {
		"schema_version": CURRENT_VERSION,
		"world_seed": world_seed,
		"created_at_utc": timestamp,
		"last_simulation_utc": timestamp,
		"last_save_utc": timestamp,
		"simulation": {
			"world_age_seconds": 0,
			"ecosystem_growth": 0.0
		}
	}


static func normalize(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var source: Dictionary = raw
	if int(source.get("schema_version", 0)) != CURRENT_VERSION:
		return {}
	if not source.has("world_seed"):
		return {}
	var simulation_value: Variant = source.get("simulation", {})
	if not simulation_value is Dictionary:
		return {}
	var simulation: Dictionary = simulation_value
	var now := int(Time.get_unix_time_from_system())
	var created_at := maxi(int(source.get("created_at_utc", now)), 0)
	var last_simulation := maxi(int(source.get("last_simulation_utc", created_at)), 0)
	var last_save := maxi(int(source.get("last_save_utc", created_at)), 0)
	return {
		"schema_version": CURRENT_VERSION,
		"world_seed": int(source.get("world_seed", DEFAULT_WORLD_SEED)),
		"created_at_utc": created_at,
		"last_simulation_utc": last_simulation,
		"last_save_utc": last_save,
		"simulation": {
			"world_age_seconds": maxi(int(simulation.get("world_age_seconds", 0)), 0),
			"ecosystem_growth": clampf(float(simulation.get("ecosystem_growth", 0.0)), 0.0, 1000000000.0)
		}
	}
