class_name PoissonDisk
extends RefCounted
## Blue-noise point sampler for organic vegetation placement.

static func sample(rect: Rect2, min_dist: float, max_attempts: int = 30, seed_value: int = 1) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	var cell_size := min_dist / sqrt(2.0)
	var grid_w := int(ceil(rect.size.x / cell_size)) + 1
	var grid_h := int(ceil(rect.size.y / cell_size)) + 1
	var grid: Array = []
	grid.resize(grid_w * grid_h)
	for i in grid.size():
		grid[i] = -1

	var points: PackedVector2Array = PackedVector2Array()
	var active: Array[int] = []

	var first := Vector2(
		rng.randf_range(rect.position.x, rect.end.x),
		rng.randf_range(rect.position.y, rect.end.y)
	)
	_add_point(first, points, active, grid, grid_w, cell_size, rect)

	while not active.is_empty():
		var active_index := rng.randi_range(0, active.size() - 1)
		var point_index: int = active[active_index]
		var origin: Vector2 = points[point_index]
		var found := false

		for _attempt in max_attempts:
			var angle := rng.randf() * TAU
			var radius := rng.randf_range(min_dist, min_dist * 2.0)
			var candidate := origin + Vector2(cos(angle), sin(angle)) * radius
			if not rect.has_point(candidate):
				continue
			if _is_valid(candidate, points, grid, grid_w, grid_h, cell_size, rect, min_dist):
				_add_point(candidate, points, active, grid, grid_w, cell_size, rect)
				found = true
				break

		if not found:
			active.remove_at(active_index)

	return points


static func _add_point(
	point: Vector2,
	points: PackedVector2Array,
	active: Array[int],
	grid: Array,
	grid_w: int,
	cell_size: float,
	rect: Rect2
) -> void:
	var index := points.size()
	points.append(point)
	active.append(index)
	var gx := int((point.x - rect.position.x) / cell_size)
	var gy := int((point.y - rect.position.y) / cell_size)
	grid[gy * grid_w + gx] = index


static func _is_valid(
	candidate: Vector2,
	points: PackedVector2Array,
	grid: Array,
	grid_w: int,
	grid_h: int,
	cell_size: float,
	rect: Rect2,
	min_dist: float
) -> bool:
	var gx := int((candidate.x - rect.position.x) / cell_size)
	var gy := int((candidate.y - rect.position.y) / cell_size)
	var min_dist_sq := min_dist * min_dist

	for y in range(maxi(gy - 2, 0), mini(gy + 3, grid_h)):
		for x in range(maxi(gx - 2, 0), mini(gx + 3, grid_w)):
			var idx: int = grid[y * grid_w + x]
			if idx < 0:
				continue
			if candidate.distance_squared_to(points[idx]) < min_dist_sq:
				return false
	return true
