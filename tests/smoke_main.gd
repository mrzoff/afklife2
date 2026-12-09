extends SceneTree
## Headless smoke: load main scene and verify world built without script errors.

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

	var island: MeshInstance3D = world.get_node_or_null("Island") as MeshInstance3D
	if island == null or island.mesh == null or island.mesh.get_surface_count() < 1:
		push_error("SMOKE Island mesh invalid")
		quit(1)
		return

	var tree_count := world.get_node_or_null("Trees")
	var residents := world.get_node_or_null("Residents")
	var birds := world.get_node_or_null("Birds")
	print(
		"SMOKE main_ok world_children=",
		world.get_child_count(),
		" trees=",
		tree_count.get_child_count() if tree_count else 0,
		" residents=",
		residents.get_child_count() if residents else 0,
		" birds=",
		birds.get_child_count() if birds else 0
	)
	quit(0)