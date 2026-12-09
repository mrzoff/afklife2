class_name EnvironmentalSimulation
extends RefCounted
## Bounded deterministic soil model. One update per absolute world-hour boundary.

static func create_initial_state(world_seed: int, world_age_seconds: int = 0) -> Dictionary:
	var cells: Array = []
	for cell_id in HabitatModel.valid_cell_ids():
		var rng := RandomNumberGenerator.new()
		rng.seed = int(hash("%d:%s:soil" % [world_seed, cell_id]))
		cells.append({"id": cell_id, "moisture": rng.randf_range(0.42, 0.72), "fertility": rng.randf_range(0.48, 0.76)})
	return {"last_step": int(floor(float(maxi(world_age_seconds, 0)) / 3600.0)), "cells": cells}

static func normalize_state(raw: Variant, world_seed: int, world_age_seconds: int = 0) -> Dictionary:
	if not raw is Dictionary:
		return create_initial_state(world_seed, world_age_seconds)
	var source: Dictionary = raw
	var values: Variant = source.get("cells", [])
	if not values is Array:
		return create_initial_state(world_seed, world_age_seconds)
	var valid_ids := HabitatModel.valid_cell_ids()
	var by_id: Dictionary = {}
	for value in values:
		if not value is Dictionary:
			continue
		var cell: Dictionary = value
		var cell_id := str(cell.get("id", ""))
		if not valid_ids.has(cell_id) or by_id.has(cell_id):
			continue
		by_id[cell_id] = {"id": cell_id, "moisture": clampf(float(cell.get("moisture", 0.55)), 0.0, 1.0), "fertility": clampf(float(cell.get("fertility", 0.60)), 0.0, 1.0)}
	var normalized_cells: Array = []
	var defaults := create_initial_state(world_seed, world_age_seconds)
	for default_cell in defaults["cells"]:
		var id := str(default_cell["id"])
		normalized_cells.append(by_id.get(id, default_cell))
	return {"last_step": clampi(int(source.get("last_step", defaults["last_step"])), 0, 100000000), "cells": normalized_cells}

static func index_by_id(state: Array) -> Dictionary:
	var result: Dictionary = {}
	for cell in state:
		if cell is Dictionary:
			result[str(cell.get("id", ""))] = cell
	return result

static func advance_one_step(state: Dictionary, plants: Array) -> Dictionary:
	var cells: Array = state.get("cells", []).duplicate(true)
	var pressure: Dictionary = {}
	for plant in plants:
		if not plant is Dictionary:
			continue
		var point := Vector2(float(plant.get("x", 0.0)), float(plant.get("z", 0.0)))
		var cell_id := HabitatModel.cell_id_at(point)
		if not cell_id.is_empty():
			pressure[cell_id] = int(pressure.get(cell_id, 0)) + 1
	for i in cells.size():
		var cell: Dictionary = cells[i]
		var demand := float(pressure.get(str(cell["id"]), 0))
		cell["moisture"] = clampf(float(cell["moisture"]) + (0.56 - float(cell["moisture"])) * 0.035 - demand * 0.00015, 0.0, 1.0)
		cell["fertility"] = clampf(float(cell["fertility"]) + (0.62 - float(cell["fertility"])) * 0.008 - demand * 0.00008, 0.0, 1.0)
		cells[i] = cell
	return {"last_step": int(state.get("last_step", 0)) + 1, "cells": cells}

static func is_suitable(point: Vector2, species: String, indexed_cells: Dictionary) -> bool:
	if not HabitatModel.is_plantable(point, species):
		return false
	if indexed_cells.is_empty():
		return true
	var cell_id := HabitatModel.cell_id_at(point)
	if cell_id.is_empty() or not indexed_cells.has(cell_id):
		return false
	var cell: Dictionary = indexed_cells[cell_id]
	var definition := PlantSpeciesCatalog.definition(species)
	if definition.is_empty():
		return false
	var moisture := float(cell.get("moisture", 0.55))
	var fertility := float(cell.get("fertility", 0.60))
	return moisture >= float(definition["moisture_min"]) - 0.12 and moisture <= float(definition["moisture_max"]) + 0.08 and fertility >= float(definition["fertility_need"]) * 0.55

static func growth_modifier(point: Vector2, species: String, indexed_cells: Dictionary) -> float:
	var cell_id := HabitatModel.cell_id_at(point)
	if cell_id.is_empty() or not indexed_cells.has(cell_id):
		return 0.90
	var cell: Dictionary = indexed_cells[cell_id]
	var definition := PlantSpeciesCatalog.definition(species)
	if definition.is_empty():
		return 1.0
	var moisture := float(cell.get("moisture", 0.55))
	var fertility := float(cell.get("fertility", 0.60))
	var moisture_fit := 1.0
	if moisture < float(definition["moisture_min"]):
		moisture_fit = 1.0 - minf((float(definition["moisture_min"]) - moisture) * 0.45, 0.18)
	elif moisture > float(definition["moisture_max"]):
		moisture_fit = 1.0 - minf((moisture - float(definition["moisture_max"])) * 0.35, 0.14)
	var fertility_need := float(definition["fertility_need"])
	var fertility_fit := clampf(0.98 + (fertility - fertility_need) * 0.10, 0.90, 1.06)
	var weight := float(definition["growth_weight"])
	return clampf((moisture_fit * fertility_fit) * weight + (1.0 - weight), 0.90, 1.06)
