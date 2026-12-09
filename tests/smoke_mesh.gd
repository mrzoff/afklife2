extends SceneTree
## Headless smoke: island/pond meshes and Poisson sampler.

func _init() -> void:
	var exit_code := 0
	var island_builder = load("res://scripts/world/island_mesh_builder.gd").new()
	var island_mesh: ArrayMesh = island_builder.build_island_mesh()
	if island_mesh == null or island_mesh.get_surface_count() < 1:
		push_error("island mesh missing")
		exit_code = 1
	else:
		print("SMOKE island_surfaces=", island_mesh.get_surface_count())

	var pond_mesh: ArrayMesh = island_builder.build_pond_mesh(Vector3(0, 1, 0), 2.5)
	if pond_mesh == null or pond_mesh.get_surface_count() < 1:
		push_error("pond mesh missing")
		exit_code = 1
	else:
		print("SMOKE pond_surfaces=", pond_mesh.get_surface_count())

	var pts: PackedVector2Array = load("res://scripts/world/poisson_disk.gd").sample(
		Rect2(-10, -10, 20, 20), 2.0, 24, 7
	)
	if pts.is_empty():
		push_error("poisson returned empty")
		exit_code = 1
	else:
		print("SMOKE poisson_points=", pts.size())

	quit(exit_code)