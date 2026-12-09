extends SceneTree
## Headless smoke: load main scene and fail if required prototype systems are missing.

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var err := change_scene_to_file("res://scenes/main/main.tscn")
	if err != OK:
		push_error("SMOKE main scene load failed: %s" % err)
		quit(1)
		return

	await process_frame
	await process_frame

	var world: Node3D = root.get_node_or_null("Main/World") as Node3D
	if world == null:
		push_error("SMOKE World node missing")
		quit(1)
		return

	var required_mesh := world.get_node_or_null("Island") as MeshInstance3D
	if required_mesh == null or required_mesh.mesh == null or required_mesh.mesh.get_surface_count() < 1:
		push_error("SMOKE Island mesh invalid")
		quit(1)
		return

	var failures := 0
	if world.get("plant_state").size() < 60:
		push_error("SMOKE saved plant state missing from world builder")
		failures += 1
	failures += _check_group(world, "Trees", 20)
	failures += _check_group(world, "Shrubs", 10)
	failures += _check_group(world, "Flowers", 10)
	failures += _check_group(world, "Residents", 3, 3)
	failures += _check_group(world, "Birds", 5, 5)
	failures += _check_node(world, "Pond")
	failures += _check_node(world, "House")

	if failures > 0:
		push_error("SMOKE main failed: %d world checks failed" % failures)
		quit(1)
		return

	print(
		"SMOKE main_ok trees=", world.get_node("Trees").get_child_count(),
		" shrubs=", world.get_node("Shrubs").get_child_count(),
		" flowers=", world.get_node("Flowers").get_child_count(),
		" residents=", world.get_node("Residents").get_child_count(),
		" birds=", world.get_node("Birds").get_child_count()
	)
	var main_scene := root.get_node_or_null("Main")
	if main_scene != null:
		main_scene.queue_free()
		await process_frame
	quit(0)


func _check_group(world: Node3D, node_name: String, minimum: int, exact: int = -1) -> int:
	var group := world.get_node_or_null(node_name)
	if group == null:
		push_error("SMOKE required group missing: %s" % node_name)
		return 1
	var count := group.get_child_count()
	if count < minimum or (exact >= 0 and count != exact):
		push_error("SMOKE %s count invalid: got %d, expected min %d%s" % [
			node_name, count, minimum, " and exact %d" % exact if exact >= 0 else ""
		])
		return 1
	return 0


func _check_node(world: Node3D, node_name: String) -> int:
	if world.get_node_or_null(node_name) == null:
		push_error("SMOKE required node missing: %s" % node_name)
		return 1
	return 0
