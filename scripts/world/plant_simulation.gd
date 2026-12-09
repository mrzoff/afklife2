class_name PlantSimulation
extends RefCounted
## Deterministic plant lifecycle and bounded natural spread.

const MAX_PLANTS := 240

# Production biological clock. Keep at 1.0 for shipping builds.
const TEST_TIME_SCALE := 1.0

# Production balance: visible early growth, then a slower path to a mature ecosystem.
const TREE_SPREAD_SECONDS := 8.0 * 3600.0
const SHRUB_SPREAD_SECONDS := 6.0 * 3600.0
const FLOWER_SPREAD_SECONDS := 4.0 * 3600.0
const ISLAND_RADIUS_X := 18.0
const ISLAND_RADIUS_Z := 14.0
# Keep vegetation off the starter pond, including a small dry-shore margin.
const POND_CENTER := Vector2(-4.5, 2.5)
const POND_CLEARANCE_RADIUS_X := 3.25
const POND_CLEARANCE_RADIUS_Z := 2.60

# Internal AFK quantum in biological seconds. Offline catch-up is subdivided into
# these steps so one long absence matches many shorter sessions for the same elapsed time.
const BIOLOGICAL_STEP_SECONDS := 3600.0


static func create_initial_plants(world_seed: int) -> Array:
	var plants: Array = []
	var land := Rect2(-14.0, -11.0, 28.0, 22.0)
	var tree_points: PackedVector2Array = PoissonDisk.sample(land, 2.6, 28, world_seed)
	var shrub_points: PackedVector2Array = PoissonDisk.sample(land, 1.7, 24, world_seed + 17)
	var flower_points: PackedVector2Array = PoissonDisk.sample(land, 1.1, 20, world_seed + 91)

	var tree_count := 0
	for point in tree_points:
		if not _is_plantable(point):
			continue
		if Vector2(point.x + 4.5, point.y - 2.5).length() < 3.4:
			continue
		if Vector2(point.x - 3.5, point.y + 1.2).length() < 3.0:
			continue
		var plant_id := "tree_%03d" % tree_count
		plants.append(_make_plant(plant_id, "tree", point, _initial_age(world_seed, plant_id, 2.0 * 3600.0)))
		tree_count += 1
		if tree_count >= 42:
			break

	var shrub_count := 0
	for point in shrub_points:
		if not _is_plantable(point):
			continue
		if Vector2(point.x + 4.5, point.y - 2.5).length() < 3.2:
			continue
		var plant_id := "shrub_%03d" % shrub_count
		plants.append(_make_plant(plant_id, "shrub", point, _initial_age(world_seed, plant_id, 1.0 * 3600.0)))
		shrub_count += 1
		if shrub_count >= 36:
			break

	var flower_count := 0
	for point in flower_points:
		if not _is_plantable(point):
			continue
		if Vector2(point.x - 3.5, point.y + 1.2).length() < 2.5:
			continue
		var plant_id := "flower_%03d" % flower_count
		plants.append(_make_plant(plant_id, "flower", point, _initial_age(world_seed, plant_id, 0.5 * 3600.0)))
		flower_count += 1
		if flower_count >= 48:
			break
	return plants


static func advance(
	source_plants: Array,
	elapsed_seconds: int,
	world_seed: int,
	biological_time_before: float = 0.0
) -> Dictionary:
	# Also clean up invalid records from saves created before habitat checks existed.
	# This keeps old pond plants from rendering or acting as spread parents.
	var plants: Array = []
	for plant in source_plants:
		var point := Vector2(float(plant.get("x", 0.0)), float(plant.get("z", 0.0)))
		if _is_plantable(point):
			plants.append(plant.duplicate(true))

	var elapsed := maxi(elapsed_seconds, 0)
	if elapsed == 0 or plants.is_empty():
		return {"plants": plants, "sprouted": 0, "matured": 0}

	# Scale only biological time. World clock / offline cap stay in real seconds.
	# Walk an absolute biological timeline so equal elapsed time matches across
	# session chops, including partial quanta (e.g. 90x1m vs 1x90m).
	var bio_start := maxf(biological_time_before, 0.0)
	var bio_end := bio_start + float(elapsed) * TEST_TIME_SCALE
	var sprouted := 0
	var matured := 0
	var cursor := bio_start
	while cursor < bio_end - 0.00001:
		var next_boundary: float = floorf(cursor / BIOLOGICAL_STEP_SECONDS) * BIOLOGICAL_STEP_SECONDS + BIOLOGICAL_STEP_SECONDS
		if next_boundary <= cursor + 0.00001:
			next_boundary = cursor + BIOLOGICAL_STEP_SECONDS
		var step_end: float = minf(next_boundary, bio_end)
		var step_bio: float = step_end - cursor
		# Spawns only on absolute quantum boundaries so partial session chops compose.
		var allow_spread := _is_quantum_boundary(step_end)
		var step := _advance_biological_step(plants, step_bio, world_seed, allow_spread)
		plants = step["plants"]
		sprouted += int(step["sprouted"])
		matured += int(step["matured"])
		cursor = step_end
	return {"plants": plants, "sprouted": sprouted, "matured": matured}


static func _is_quantum_boundary(biological_time: float) -> bool:
	if biological_time <= 0.0:
		return false
	var scaled: float = biological_time / BIOLOGICAL_STEP_SECONDS
	return absf(scaled - roundf(scaled)) <= 0.00001


static func _advance_biological_step(
	plants: Array,
	biological_dt: float,
	world_seed: int,
	allow_spread: bool
) -> Dictionary:
	var matured := 0
	for i in plants.size():
		var plant: Dictionary = plants[i]
		var old_stage := growth_stage(str(plant.get("species", "")), float(plant.get("age_seconds", 0.0)))
		plant["age_seconds"] = float(plant.get("age_seconds", 0.0)) + biological_dt
		var new_stage := growth_stage(str(plant.get("species", "")), float(plant["age_seconds"]))
		if new_stage > old_stage:
			matured += 1
		plant["spread_seconds"] = float(plant.get("spread_seconds", 0.0)) + biological_dt
		plants[i] = plant

	var sprouted := 0
	if not allow_spread:
		return {"plants": plants, "sprouted": sprouted, "matured": matured}

	var parent_count := plants.size()
	for i in parent_count:
		if plants.size() >= MAX_PLANTS:
			break
		var parent: Dictionary = plants[i]
		var species := str(parent.get("species", ""))
		if growth_stage(species, float(parent.get("age_seconds", 0.0))) < 2:
			continue
		var interval := _spread_interval(species)
		if interval <= 0.0:
			continue
		var spread_time := float(parent.get("spread_seconds", 0.0))
		var available := int(floor(spread_time / interval))
		if available <= 0:
			continue
		# With quantum-boundary spawning, available is normally 0–1 per parent per hour.
		var spread_count := int(parent.get("spread_count", 0))
		for attempt in available:
			if plants.size() >= MAX_PLANTS:
				break
			var child := _try_spawn(parent, spread_count + attempt + 1, world_seed, plants)
			if not child.is_empty():
				plants.append(child)
				sprouted += 1
		parent["spread_seconds"] = fmod(spread_time, interval)
		# Consume completed intervals so spawn ordinals stay aligned with biology time.
		parent["spread_count"] = spread_count + available
		plants[i] = parent
	return {"plants": plants, "sprouted": sprouted, "matured": matured}


static func growth_stage(species: String, age_seconds: float) -> int:
	match species:
		"tree":
			if age_seconds < 3600.0:
				return 0
			if age_seconds < 6.0 * 3600.0:
				return 1
			return 2
		"shrub":
			if age_seconds < 3600.0:
				return 0
			if age_seconds < 6.5 * 3600.0:
				return 1
			return 2
		"flower":
			if age_seconds < 1.5 * 3600.0:
				return 0
			if age_seconds < 6.0 * 3600.0:
				return 1
			return 2
	return 0


static func _initial_age(world_seed: int, plant_id: String, max_age_seconds: float) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(hash("%d:%s:initial_age" % [world_seed, plant_id]))
	return rng.randf_range(0.0, max_age_seconds)


static func _make_plant(plant_id: String, species: String, point: Vector2, age: float) -> Dictionary:
	return {
		"id": plant_id,
		"species": species,
		"x": point.x,
		"z": point.y,
		"age_seconds": age,
		"spread_seconds": 0.0,
		"spread_count": 0
	}


static func _is_plantable(point: Vector2) -> bool:
	var nx := point.x / ISLAND_RADIUS_X
	var nz := point.y / ISLAND_RADIUS_Z
	if sqrt(nx * nx + nz * nz) >= 0.78:
		return false

	var pond_local := point - POND_CENTER
	var pond_x := pond_local.x / POND_CLEARANCE_RADIUS_X
	var pond_z := pond_local.y / POND_CLEARANCE_RADIUS_Z
	return pond_x * pond_x + pond_z * pond_z >= 1.0


static func _spread_interval(species: String) -> float:
	match species:
		"tree":
			return TREE_SPREAD_SECONDS
		"shrub":
			return SHRUB_SPREAD_SECONDS
		"flower":
			return FLOWER_SPREAD_SECONDS
	return 0.0


static func _try_spawn(parent: Dictionary, ordinal: int, world_seed: int, existing: Array) -> Dictionary:
	var parent_id := str(parent.get("id", "plant"))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(hash("%d:%s:%d" % [world_seed, parent_id, ordinal]))
	var origin := Vector2(float(parent.get("x", 0.0)), float(parent.get("z", 0.0)))
	for _attempt in 8:
		var angle := rng.randf_range(0.0, TAU)
		var distance := rng.randf_range(1.4, 3.2)
		var point := origin + Vector2(cos(angle), sin(angle)) * distance
		if not _is_plantable(point):
			continue
		if Vector2(point.x + 4.5, point.y - 2.5).length() < 3.5:
			continue
		if Vector2(point.x - 3.5, point.y + 1.2).length() < 3.2:
			continue
		var too_close := false
		for other in existing:
			var other_position := Vector2(float(other.get("x", 0.0)), float(other.get("z", 0.0)))
			if point.distance_squared_to(other_position) < 1.35 * 1.35:
				too_close = true
				break
		if too_close:
			continue
		var species := str(parent.get("species", ""))
		var new_id := "%s_s%d" % [parent_id, ordinal]
		return _make_plant(new_id, species, point, 0.0)
	return {}
