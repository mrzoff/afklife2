class_name GameSaveData
extends RefCounted
## Versioned authoritative state. Scene nodes and meshes are never persisted.

const CURRENT_VERSION := 3
const DEFAULT_WORLD_SEED := 20261209
const VALID_SPECIES := ["tree", "shrub", "flower"]


static func create_new(world_seed: int = DEFAULT_WORLD_SEED, now_utc: int = -1) -> Dictionary:
	var timestamp := now_utc if now_utc >= 0 else int(Time.get_unix_time_from_system())
	return {
		"schema_version": CURRENT_VERSION,
		"world_seed": world_seed,
		"created_at_utc": timestamp,
		"last_simulation_utc": timestamp,
		"last_save_utc": timestamp,
		"plants_initialized": false,
		"plants": [],
		"environment": EnvironmentalSimulation.create_initial_state(world_seed, 0),
		"simulation": {
			"world_age_seconds": 0,
			"ecosystem_growth": 0.0
		}
	}


static func normalize(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var source: Dictionary = raw
	var source_version := int(source.get("schema_version", 0))
	if source_version < 1 or source_version > CURRENT_VERSION:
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

	var plants: Array = []
	var initialized := false
	if source_version >= 2:
		var plants_value: Variant = source.get("plants", [])
		if not plants_value is Array:
			return {}
		initialized = bool(source.get("plants_initialized", false))
		for value in plants_value:
			if plants.size() >= 240:
				break
			if not value is Dictionary:
				continue
			var plant: Dictionary = value
			var species := str(plant.get("species", ""))
			if not VALID_SPECIES.has(species):
				continue
			var plant_id := str(plant.get("id", ""))
			if plant_id.is_empty():
				continue
			var x := clampf(float(plant.get("x", 0.0)), -1000.0, 1000.0)
			var z := clampf(float(plant.get("z", 0.0)), -1000.0, 1000.0)
			if not HabitatModel.is_plantable(Vector2(x, z), species):
				continue
			plants.append({
				"id": plant_id,
				"species": species,
				"x": x,
				"z": z,
				"age_seconds": clampf(float(plant.get("age_seconds", 0.0)), 0.0, 315360000.0),
				"spread_seconds": clampf(float(plant.get("spread_seconds", 0.0)), 0.0, 31536000.0),
				"spread_count": clampi(int(plant.get("spread_count", 0)), 0, 100000)
			})
		if initialized and plants.is_empty():
			# An intentionally empty initialized ecosystem is valid.
			initialized = true

	var environment := EnvironmentalSimulation.normalize_state(
		source.get("environment", {}),
		int(source.get("world_seed", DEFAULT_WORLD_SEED)),
		maxi(int(simulation.get("world_age_seconds", 0)), 0)
	)
	return {
		"schema_version": CURRENT_VERSION,
		"world_seed": int(source.get("world_seed", DEFAULT_WORLD_SEED)),
		"created_at_utc": created_at,
		"last_simulation_utc": last_simulation,
		"last_save_utc": last_save,
		"plants_initialized": initialized,
		"plants": plants,
		"environment": environment,
		"simulation": {
			"world_age_seconds": maxi(int(simulation.get("world_age_seconds", 0)), 0),
			"ecosystem_growth": clampf(float(simulation.get("ecosystem_growth", 0.0)), 0.0, 1000000000.0)
		}
	}
