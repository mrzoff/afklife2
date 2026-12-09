class_name IslandMeshBuilder
extends RefCounted
## Builds a soft irregular island mesh with a shallow side skirt and pond hole.

const TOP_COLOR := Color(0.45, 0.62, 0.38)
const SIDE_COLOR := Color(0.55, 0.45, 0.32)
const SAND_COLOR := Color(0.78, 0.70, 0.52)
const POND_COLOR := Color(0.35, 0.58, 0.68)

var radius_x: float = 18.0
var radius_z: float = 14.0
var segments: int = 64
var height: float = 1.15
var skirt_depth: float = 2.4
var noise_amp: float = 0.18
var seed_value: int = 42


func build_island_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	var rim: PackedVector2Array = PackedVector2Array()
	rim.resize(segments)
	for i in segments:
		var t := float(i) / float(segments) * TAU
		var warp := 1.0 + sin(t * 3.0 + 0.4) * noise_amp + cos(t * 5.0 - 1.1) * (noise_amp * 0.55)
		warp += rng.randf_range(-0.03, 0.03)
		rim[i] = Vector2(cos(t) * radius_x * warp, sin(t) * radius_z * warp)

	var center := Vector3.ZERO
	_add_top_disk(st, center, rim, height, TOP_COLOR)
	_add_sand_ring(st, rim, height, 1.15, SAND_COLOR)
	_add_skirt(st, rim, height, skirt_depth, SIDE_COLOR)

	st.generate_normals()
	return st.commit()


func build_pond_mesh(pond_center: Vector3, pond_radius: float = 2.8) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 32
	var y := pond_center.y
	var center := Vector3(pond_center.x, y, pond_center.z)
	for i in segs:
		var t0 := float(i) / float(segs) * TAU
		var t1 := float(i + 1) / float(segs) * TAU
		var warp0 := 1.0 + sin(t0 * 2.0) * 0.08
		var warp1 := 1.0 + sin(t1 * 2.0) * 0.08
		var p0 := center + Vector3(cos(t0) * pond_radius * warp0, 0.0, sin(t0) * pond_radius * 0.75 * warp0)
		var p1 := center + Vector3(cos(t1) * pond_radius * warp1, 0.0, sin(t1) * pond_radius * 0.75 * warp1)
		_add_tri(st, center, p0, p1, POND_COLOR)
	st.generate_normals()
	return st.commit()


func sample_height(world_x: float, world_z: float) -> float:
	var nx := world_x / radius_x
	var nz := world_z / radius_z
	var d := sqrt(nx * nx + nz * nz)
	if d > 1.05:
		return -skirt_depth
	return height


func _add_top_disk(st: SurfaceTool, center: Vector3, rim: PackedVector2Array, y: float, color: Color) -> void:
	var c := Vector3(center.x, y, center.z)
	for i in rim.size():
		var a: Vector2 = rim[i]
		var b: Vector2 = rim[(i + 1) % rim.size()]
		var pa := Vector3(a.x, y, a.y)
		var pb := Vector3(b.x, y, b.y)
		_add_tri(st, c, pa, pb, color)


func _add_sand_ring(st: SurfaceTool, rim: PackedVector2Array, y: float, width: float, color: Color) -> void:
	for i in rim.size():
		var a: Vector2 = rim[i]
		var b: Vector2 = rim[(i + 1) % rim.size()]
		var na := a.normalized()
		var nb := b.normalized()
		var a_out := a + na * width
		var b_out := b + nb * width
		var pa := Vector3(a.x, y - 0.02, a.y)
		var pb := Vector3(b.x, y - 0.02, b.y)
		var pao := Vector3(a_out.x, y - 0.08, a_out.y)
		var pbo := Vector3(b_out.x, y - 0.08, b_out.y)
		_add_tri(st, pa, pao, pbo, color)
		_add_tri(st, pa, pbo, pb, color)


func _add_skirt(st: SurfaceTool, rim: PackedVector2Array, top_y: float, depth: float, color: Color) -> void:
	var bottom_y := top_y - depth
	for i in rim.size():
		var a: Vector2 = rim[i]
		var b: Vector2 = rim[(i + 1) % rim.size()]
		var na := a.normalized()
		var nb := b.normalized()
		var a_out := a + na * 1.15
		var b_out := b + nb * 1.15
		var top_a := Vector3(a_out.x, top_y - 0.08, a_out.y)
		var top_b := Vector3(b_out.x, top_y - 0.08, b_out.y)
		var bot_a := Vector3(a_out.x * 0.92, bottom_y, a_out.y * 0.92)
		var bot_b := Vector3(b_out.x * 0.92, bottom_y, b_out.y * 0.92)
		_add_tri(st, top_a, bot_a, bot_b, color)
		_add_tri(st, top_a, bot_b, top_b, color)


func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	st.set_color(color)
	st.add_vertex(a)
	st.set_color(color)
	st.add_vertex(b)
	st.set_color(color)
	st.add_vertex(c)
