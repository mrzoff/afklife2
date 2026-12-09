extends Node3D
## Builds Visual Prototype 0.1: island, pond, vegetation, house, residents, birds.

const IslandMeshBuilderScn = preload("res://scripts/world/island_mesh_builder.gd")
const PoissonDiskScn = preload("res://scripts/world/poisson_disk.gd")
const ResidentScript = preload("res://scripts/residents/simple_resident.gd")
const BirdScript = preload("res://scripts/animals/simple_bird.gd")

@export var world_seed: int = 20261209
var plant_state: Array = []

const TREE_COLORS := [
	Color(0.28, 0.48, 0.30),
	Color(0.34, 0.55, 0.33),
	Color(0.24, 0.42, 0.28),
	Color(0.40, 0.58, 0.34),
]
const SHRUB_COLOR := Color(0.33, 0.52, 0.29)
const FLOWER_COLORS := [
	Color(0.86, 0.55, 0.62),
	Color(0.90, 0.78, 0.42),
	Color(0.75, 0.70, 0.88),
]


func _ready() -> void:
	_build()


func _build() -> void:
	_clear_children()
	_add_ocean()
	_add_lighting()

	var island_builder = IslandMeshBuilderScn.new()
	island_builder.seed_value = world_seed
	var island_mesh: ArrayMesh = island_builder.build_island_mesh()
	var island := MeshInstance3D.new()
	island.name = "Island"
	island.mesh = island_mesh
	island.material_override = _vertex_color_material()
	add_child(island)

	var pond_center := Vector3(-4.5, island_builder.height + 0.03, 2.5)
	var pond := MeshInstance3D.new()
	pond.name = "Pond"
	pond.mesh = island_builder.build_pond_mesh(pond_center, 2.7)
	pond.material_override = _vertex_color_material(0.92)
	add_child(pond)

	_render_vegetation(island_builder, plant_state)
	_add_house(Vector3(3.5, island_builder.height, -1.2))
	_add_residents(island_builder.height)
	_add_birds(island_builder.height)
	_add_paths(island_builder.height)


func _clear_children() -> void:
	for child in get_children():
		remove_child(child)
		child.free()


func _add_ocean() -> void:
	var ocean := MeshInstance3D.new()
	ocean.name = "Ocean"
	var plane := PlaneMesh.new()
	plane.size = Vector2(120, 120)
	ocean.mesh = plane
	ocean.position = Vector3(0.0, 0.05, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.62, 0.74)
	mat.roughness = 0.35
	mat.metallic = 0.05
	ocean.material_override = mat
	add_child(ocean)


func _add_lighting() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-48, 35, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)

	var env_node := WorldEnvironment.new()
	env_node.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.72, 0.88)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.78, 0.84)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env_node.environment = env
	add_child(env_node)


func refresh_vegetation(saved_plants: Array) -> void:
	plant_state = saved_plants.duplicate(true)
	var island_builder = IslandMeshBuilderScn.new()
	island_builder.seed_value = world_seed
	_render_vegetation(island_builder, plant_state)


func _render_vegetation(island_builder, saved_plants: Array) -> void:
	for node_name in ["Trees", "Shrubs", "Flowers"]:
		var old_group := get_node_or_null(node_name)
		if old_group != null:
			remove_child(old_group)
			old_group.queue_free()

	var trees := Node3D.new()
	trees.name = "Trees"
	add_child(trees)
	var shrubs := Node3D.new()
	shrubs.name = "Shrubs"
	add_child(shrubs)
	var flowers := Node3D.new()
	flowers.name = "Flowers"
	add_child(flowers)

	for plant in saved_plants:
		var species := str(plant.get("species", ""))
		var point := Vector2(float(plant.get("x", 0.0)), float(plant.get("z", 0.0)))
		var stage := PlantSimulation.growth_stage(species, float(plant.get("age_seconds", 0.0)))
		var stage_scale: float = [0.28, 0.66, 1.0][stage]
		var plant_id := str(plant.get("id", "plant"))
		match species:
			"tree":
				var color_index := absi(hash(plant_id)) % TREE_COLORS.size()
				var tree := _make_tree(TREE_COLORS[color_index], stage_scale * (0.85 + float(color_index) * 0.12))
				tree.position = Vector3(point.x, island_builder.height, point.y)
				tree.rotate_y(float(absi(hash(plant_id)) % 628) / 100.0)
				tree.name = plant_id
				trees.add_child(tree)
			"shrub":
				var shrub := _make_shrub()
				shrub.scale = Vector3.ONE * stage_scale
				shrub.position = Vector3(point.x, island_builder.height, point.y)
				shrub.name = plant_id
				shrubs.add_child(shrub)
			"flower":
				var color_index := absi(hash(plant_id)) % FLOWER_COLORS.size()
				var flower := _make_flower(FLOWER_COLORS[color_index])
				flower.scale = Vector3.ONE * stage_scale
				flower.position = Vector3(point.x, island_builder.height, point.y)
				flower.name = plant_id
				flowers.add_child(flower)


func _is_plantable(p: Vector2, island_builder) -> bool:
	var nx: float = p.x / island_builder.radius_x
	var nz: float = p.y / island_builder.radius_z
	var d := sqrt(nx * nx + nz * nz)
	return d < 0.78


func _make_tree(canopy_color: Color, scale_factor: float) -> Node3D:
	var root := Node3D.new()
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.12
	trunk_mesh.bottom_radius = 0.18
	trunk_mesh.height = 1.1
	trunk.mesh = trunk_mesh
	trunk.position.y = 0.55
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.42, 0.28, 0.18)
	trunk.material_override = trunk_mat
	root.add_child(trunk)

	var canopy := MeshInstance3D.new()
	var canopy_mesh := SphereMesh.new()
	canopy_mesh.radius = 0.75
	canopy_mesh.height = 1.15
	canopy.mesh = canopy_mesh
	canopy.position.y = 1.45
	var canopy_mat := StandardMaterial3D.new()
	canopy_mat.albedo_color = canopy_color
	canopy.material_override = canopy_mat
	root.add_child(canopy)
	root.scale = Vector3.ONE * scale_factor
	return root


func _make_shrub() -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.35
	mesh.height = 0.55
	body.mesh = mesh
	body.position.y = 0.25
	var mat := StandardMaterial3D.new()
	mat.albedo_color = SHRUB_COLOR
	body.material_override = mat
	root.add_child(body)
	return root


func _make_flower(color: Color) -> Node3D:
	var root := Node3D.new()
	var stem := MeshInstance3D.new()
	var stem_mesh := CylinderMesh.new()
	stem_mesh.top_radius = 0.02
	stem_mesh.bottom_radius = 0.025
	stem_mesh.height = 0.28
	stem.mesh = stem_mesh
	stem.position.y = 0.14
	var stem_mat := StandardMaterial3D.new()
	stem_mat.albedo_color = Color(0.30, 0.48, 0.26)
	stem.material_override = stem_mat
	root.add_child(stem)

	var bloom := MeshInstance3D.new()
	var bloom_mesh := SphereMesh.new()
	bloom_mesh.radius = 0.08
	bloom_mesh.height = 0.1
	bloom.mesh = bloom_mesh
	bloom.position.y = 0.30
	var bloom_mat := StandardMaterial3D.new()
	bloom_mat.albedo_color = color
	bloom.material_override = bloom_mat
	root.add_child(bloom)
	return root


func _add_house(origin: Vector3) -> void:
	var house := Node3D.new()
	house.name = "House"
	house.position = origin

	var base := MeshInstance3D.new()
	var base_mesh := BoxMesh.new()
	base_mesh.size = Vector3(2.4, 1.4, 2.0)
	base.mesh = base_mesh
	base.position.y = 0.7
	var base_mat := StandardMaterial3D.new()
	base_mat.albedo_color = Color(0.76, 0.62, 0.46)
	base.material_override = base_mat
	house.add_child(base)

	var roof := MeshInstance3D.new()
	var roof_mesh := PrismMesh.new()
	roof_mesh.size = Vector3(2.7, 1.0, 2.3)
	roof.mesh = roof_mesh
	roof.position.y = 1.85
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.62, 0.34, 0.28)
	roof.material_override = roof_mat
	house.add_child(roof)

	var door := MeshInstance3D.new()
	var door_mesh := BoxMesh.new()
	door_mesh.size = Vector3(0.55, 0.95, 0.08)
	door.mesh = door_mesh
	door.position = Vector3(0.0, 0.48, 1.02)
	var door_mat := StandardMaterial3D.new()
	door_mat.albedo_color = Color(0.40, 0.24, 0.16)
	door.material_override = door_mat
	house.add_child(door)

	add_child(house)


func _add_residents(ground_y: float) -> void:
	var group := Node3D.new()
	group.name = "Residents"
	add_child(group)

	var spots := [
		Vector3(2.2, ground_y, 0.4),
		Vector3(4.6, ground_y, -0.2),
		Vector3(3.1, ground_y, -2.6),
	]
	var colors := [
		Color(0.55, 0.70, 0.82),
		Color(0.82, 0.64, 0.48),
		Color(0.70, 0.74, 0.52),
	]
	for i in spots.size():
		var resident := _make_resident(colors[i])
		resident.position = spots[i]
		resident.name = "Resident_%d" % (i + 1)
		resident.set_script(ResidentScript)
		group.add_child(resident)


func _make_resident(shirt: Color) -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.18
	body_mesh.height = 0.7
	body.mesh = body_mesh
	body.position.y = 0.45
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = shirt
	body.material_override = body_mat
	root.add_child(body)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.16
	head_mesh.height = 0.32
	head.mesh = head_mesh
	head.position.y = 0.95
	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = Color(0.90, 0.76, 0.64)
	head.material_override = head_mat
	root.add_child(head)
	return root


func _add_birds(ground_y: float) -> void:
	var group := Node3D.new()
	group.name = "Birds"
	add_child(group)

	var starts := [
		Vector3(-2.0, ground_y + 2.2, 4.0),
		Vector3(6.0, ground_y + 2.5, 3.0),
		Vector3(-6.5, ground_y + 2.0, -3.5),
		Vector3(1.5, ground_y + 2.8, -5.0),
		Vector3(-1.0, ground_y + 2.3, 0.5),
	]
	for i in starts.size():
		var bird := _make_bird()
		bird.position = starts[i]
		bird.name = "Bird_%d" % (i + 1)
		bird.set_script(BirdScript)
		group.add_child(bird)


func _make_bird() -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	var body_mesh := SphereMesh.new()
	body_mesh.radius = 0.12
	body_mesh.height = 0.18
	body.mesh = body_mesh
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.35, 0.36, 0.38)
	body.material_override = body_mat
	root.add_child(body)

	var wing := MeshInstance3D.new()
	var wing_mesh := BoxMesh.new()
	wing_mesh.size = Vector3(0.34, 0.03, 0.12)
	wing.mesh = wing_mesh
	wing.position = Vector3(0.0, 0.02, 0.0)
	wing.material_override = body_mat
	root.add_child(wing)
	return root


func _add_paths(ground_y: float) -> void:
	var path := MeshInstance3D.new()
	path.name = "StarterPath"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.1, 0.04, 4.2)
	path.mesh = mesh
	path.position = Vector3(2.0, ground_y + 0.02, 1.8)
	path.rotation_degrees.y = 28.0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.62, 0.52, 0.38)
	path.material_override = mat
	add_child(path)


func _vertex_color_material(alpha: float = 1.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.85
	if alpha < 0.999:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(1, 1, 1, alpha)
	return mat
