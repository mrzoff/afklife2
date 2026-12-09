class_name PlantSpeciesCatalog
extends RefCounted
## Small data-driven species requirements used by habitat and growth systems.

const DEFINITIONS := {
	"tree": {"moisture_min": 0.30, "moisture_max": 0.82, "fertility_need": 0.42, "growth_weight": 1.0},
	"shrub": {"moisture_min": 0.24, "moisture_max": 0.88, "fertility_need": 0.34, "growth_weight": 0.85},
	"flower": {"moisture_min": 0.36, "moisture_max": 0.90, "fertility_need": 0.50, "growth_weight": 0.70}
}

static func is_valid_species(species: String) -> bool:
	return DEFINITIONS.has(species)

static func definition(species: String) -> Dictionary:
	return DEFINITIONS.get(species, {})
