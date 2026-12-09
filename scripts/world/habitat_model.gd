class_name HabitatModel
extends RefCounted
## Authoritative analytic habitat mask. Plant coordinates remain continuous.

const ISLAND_RADIUS_X := 18.0
const ISLAND_RADIUS_Z := 14.0
const LAND_LIMIT := 0.78
const POND_CENTER := Vector2(-4.5, 2.5)
const POND_WATER_RX := 3.05
const POND_WATER_RZ := 2.30
const POND_SHORE_RX := 4.0
const POND_SHORE_RZ := 3.25
const CELL_SIZE := 2.0
const GRID_MIN_X := -18.0
const GRID_MIN_Z := -14.0
const GRID_WIDTH := 18
const GRID_HEIGHT := 14

static func classify(point: Vector2) -> String:
	var nx := point.x / ISLAND_RADIUS_X
	var nz := point.y / ISLAND_RADIUS_Z
	if sqrt(nx * nx + nz * nz) >= LAND_LIMIT:
		return "out_of_bounds"
	var pond := point - POND_CENTER
	var water_d := (pond.x * pond.x) / (POND_WATER_RX * POND_WATER_RX) + (pond.y * pond.y) / (POND_WATER_RZ * POND_WATER_RZ)
	if water_d <= 1.0:
		return "water"
	var shore_d := (pond.x * pond.x) / (POND_SHORE_RX * POND_SHORE_RX) + (pond.y * pond.y) / (POND_SHORE_RZ * POND_SHORE_RZ)
	if shore_d <= 1.0:
		return "shore"
	return "dry_land"

static func is_plantable(point: Vector2, species: String = "") -> bool:
	if classify(point) != "dry_land":
		return false
	return species.is_empty() or PlantSpeciesCatalog.is_valid_species(species)

static func cell_id_at(point: Vector2) -> String:
	if classify(point) != "dry_land":
		return ""
	var ix := int(floor((point.x - GRID_MIN_X) / CELL_SIZE))
	var iz := int(floor((point.y - GRID_MIN_Z) / CELL_SIZE))
	if ix < 0 or ix >= GRID_WIDTH or iz < 0 or iz >= GRID_HEIGHT:
		return ""
	if classify(cell_center(ix, iz)) != "dry_land":
		return ""
	return "hab_%02d_%02d" % [ix, iz]

static func cell_center(ix: int, iz: int) -> Vector2:
	return Vector2(GRID_MIN_X + (float(ix) + 0.5) * CELL_SIZE, GRID_MIN_Z + (float(iz) + 0.5) * CELL_SIZE)

static func valid_cell_ids() -> Array:
	var ids: Array = []
	for iz in GRID_HEIGHT:
		for ix in GRID_WIDTH:
			if classify(cell_center(ix, iz)) == "dry_land":
				ids.append("hab_%02d_%02d" % [ix, iz])
	return ids
