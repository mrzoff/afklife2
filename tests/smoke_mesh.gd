extends SceneTree
## Headless checks for island/pond mesh generation and deterministic Poisson placement.

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var exit_code := 0
	var island_builder = load("res://scripts/world/island_mesh_builder.gd").new()
	var island_mesh: ArrayMesh = island_builder.build_island_mesh()
	if island_mesh == null or island_mesh.get_surface_count() < 1:
		push_error("SMOKE island mesh missing or empty")
		exit_code = 1
	else:
		print("SMOKE island_surfaces=", island_mesh.get_surface_count())

	var pond_mesh: ArrayMesh = island_builder.build_pond_mesh(Vector3(0, 1, 0), 2.5)
	if pond_mesh == null or pond_mesh.get_surface_count() < 1:
		push_error("SMOKE pond mesh missing or empty")
		exit_code = 1
	else:
		print("SMOKE pond_surfaces=", pond_mesh.get_surface_count())

	var rect := Rect2(-10, -10, 20, 20)
	var min_dist := 2.0
	var points: PackedVector2Array = load("res://scripts/world/poisson_disk.gd").sample(
		rect, min_dist, 24, 7
	)
	var repeated: PackedVector2Array = load("res://scripts/world/poisson_disk.gd").sample(
		rect, min_dist, 24, 7
	)
	if points.is_empty():
		push_error("SMOKE poisson returned no points")
		exit_code = 1
	elif points.size() != repeated.size():
		push_error("SMOKE poisson is not deterministic: point count differs")
		exit_code = 1
	else:
		for i in range(points.size()):
			if not rect.has_point(points[i]):
				push_error("SMOKE poisson point outside sampling rect at index %d" % i)
				exit_code = 1
			if points[i].distance_squared_to(repeated[i]) > 0.000001:
				push_error("SMOKE poisson is not deterministic at index %d" % i)
				exit_code = 1
			for j in range(i + 1, points.size()):
				if points[i].distance_squared_to(points[j]) < min_dist * min_dist - 0.0001:
					push_error("SMOKE poisson minimum spacing violated: %d / %d" % [i, j])
					exit_code = 1
		print("SMOKE poisson_points=", points.size(), " deterministic_and_spacing_checked")

	quit(exit_code)
