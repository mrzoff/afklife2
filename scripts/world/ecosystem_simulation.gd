class_name EcosystemSimulation
extends RefCounted
## Single authoritative update order for offline and foreground catch-up.

const STEP_SECONDS := 3600

static func advance(save_data: Dictionary, elapsed_seconds: int, world_age_before: int) -> Dictionary:
	if save_data.is_empty():
		return {"ok": false, "error": "Ecosystem state is empty"}
	var elapsed := maxi(elapsed_seconds, 0)
	var world_seed := int(save_data.get("world_seed", GameSaveData.DEFAULT_WORLD_SEED))
	var plants: Array = save_data.get("plants", []).duplicate(true)
	var environment: Dictionary = EnvironmentalSimulation.normalize_state(save_data.get("environment", {}), world_seed, world_age_before)
	var cursor := maxi(world_age_before, 0)
	var finish := cursor + elapsed
	var matured := 0
	var sprouted := 0
	var environment_steps := 0
	while cursor < finish:
		var target_step := int(floor(float(cursor) / float(STEP_SECONDS)))
		while int(environment.get("last_step", 0)) < target_step:
			environment = EnvironmentalSimulation.advance_one_step(environment, plants)
			environment_steps += 1
		var next_boundary := (int(floor(float(cursor) / float(STEP_SECONDS))) + 1) * STEP_SECONDS
		var segment_end := mini(finish, next_boundary)
		var plant_report := PlantSimulation.advance(plants, segment_end - cursor, world_seed, float(cursor), environment.get("cells", []))
		plants = plant_report["plants"]
		matured += int(plant_report.get("matured", 0))
		sprouted += int(plant_report.get("sprouted", 0))
		cursor = segment_end
	save_data["plants"] = plants
	save_data["environment"] = environment
	return {"ok": true, "plants_matured": matured, "plants_sprouted": sprouted, "plant_count": plants.size(), "environment_steps": environment_steps, "habitat_cells": environment.get("cells", []).size()}
