extends Node3D

@onready var rng = RandomNumberGenerator.new()

const CONCRETE_WALL_COLOR = Color(0.7, 0.7, 0.7)
const METAL_PAINTED_COLOR = Color(0.5, 0.5, 0.5)
const METAL_RUSTY_COLOR = Color(0.2, 0.2, 0.2)
const PLASTIC_DARK_COLOR = Color(0.1, 0.1, 0.1)

var _mat_cache := {}

func _get_mat(mat_name: String) -> Material:
	if _mat_cache.has(mat_name):
		return _mat_cache[mat_name]
	var mat: Material = null
	var path := "res://scripts/visual/material_lib.gd"
	if ResourceLoader.exists(path):
		var lib = load(path)
		if lib != null and lib.has_method("get_material"):
			mat = lib.get_material(mat_name)
	if mat == null:
		var m := StandardMaterial3D.new()
		match mat_name:
			"concrete_wall": m.albedo_color = CONCRETE_WALL_COLOR
			"metal_painted": m.albedo_color = METAL_PAINTED_COLOR
			"metal_rusty": m.albedo_color = METAL_RUSTY_COLOR
			"plastic_dark": m.albedo_color = PLASTIC_DARK_COLOR
			"dirt": m.albedo_color = Color(0.35, 0.27, 0.18)
			_: m.albedo_color = Color(0.5, 0.5, 0.5)
		mat = m
	_mat_cache[mat_name] = mat
	return mat

func _ready() -> void:
	rng.seed = 5
	_build_hub_cover_props()

func _build_hub_cover_props() -> void:
	var cover_count = 28
	for i in range(cover_count):
		var prop_type = rng.randi() % 6
		match prop_type:
			0:
				_add_concrete_jersey_barrier()
			1:
				_add_steel_cargo_crate()
			2:
				_add_wooden_pallet()
			3:
				_add_sandbag_wall()
			4:
				_add_utility_cart()
			5:
				_add_concrete_jersey_barrier() # Duplicate for variety

func _add_concrete_jersey_barrier() -> void:
	var barrier = StaticBody3D.new()
	barrier.name = "ConcreteJerseyBarrier"
	add_child(barrier)
	
	var mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = _create_tapered_box_mesh(Vector3(3, 0.8, 0.2))
	mesh_instance.material_override = _get_mat("concrete_wall")
	barrier.add_child(mesh_instance)
	
	var dirt_box = BoxMesh.new()
	dirt_box.size = Vector3(3, 0.2, 0.2)
	var dirt_instance = MeshInstance3D.new()
	dirt_instance.mesh = dirt_box
	dirt_instance.transform.origin.y = -0.3
	dirt_instance.material_override = _get_mat("dirt")
	barrier.add_child(dirt_instance)
	
	_place_cover_prop(barrier)

func _add_steel_cargo_crate() -> void:
	var crate = StaticBody3D.new()
	crate.name = "SteelCargoCrate"
	add_child(crate)
	
	var box_mesh = BoxMesh.new()
	box_mesh.size = Vector3(1.2, 1.2, 1.2)
	var mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = box_mesh
	mesh_instance.material_override = _get_mat("metal_painted")
	crate.add_child(mesh_instance)
	
	var trim_box = BoxMesh.new()
	trim_box.size = Vector3(1.15, 1.15, 1.15)
	var trim_instance = MeshInstance3D.new()
	trim_instance.mesh = trim_box
	trim_instance.material_override = _get_mat("metal_rusty")
	trim_instance.transform.origin += Vector3(-0.05, -0.05, -0.05)
	crate.add_child(trim_instance)
	
	_place_cover_prop(crate)

func _add_wooden_pallet() -> void:
	var pallet = StaticBody3D.new()
	pallet.name = "WoodenPallet"
	add_child(pallet)
	
	var box_mesh = BoxMesh.new()
	box_mesh.size = Vector3(1.2, 0.2, 1.2)
	var mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = box_mesh
	mesh_instance.material_override = _get_mat("plastic_dark")
	pallet.add_child(mesh_instance)
	
	for i in range(4):
		var plank_mesh = BoxMesh.new()
		plank_mesh.size = Vector3(0.1, 0.1, 1.2)
		var plank_instance = MeshInstance3D.new()
		plank_instance.mesh = plank_mesh
		plank_instance.material_override = _get_mat("dirt")
		plank_instance.transform.origin.x = -0.6 if i % 2 == 0 else 0.6
		plank_instance.transform.origin.z = -0.6 if i < 2 else 0.6
		pallet.add_child(plank_instance)
	
	_place_cover_prop(pallet)

func _add_sandbag_wall() -> void:
	var wall = StaticBody3D.new()
	wall.name = "SandbagWall"
	add_child(wall)
	
	var box_mesh = CapsuleMesh.new()
	box_mesh.radius = 0.5
	box_mesh.height = 1.0
	var mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = box_mesh
	mesh_instance.material_override = _get_mat("concrete_wall")
	wall.add_child(mesh_instance)
	
	var dirt_box = BoxMesh.new()
	dirt_box.size = Vector3(1.0, 0.1, 1.0)
	var dirt_instance = MeshInstance3D.new()
	dirt_instance.mesh = dirt_box
	dirt_instance.transform.origin.y = -0.4
	dirt_instance.material_override = _get_mat("dirt")
	wall.add_child(dirt_instance)
	
	_place_cover_prop(wall)

func _add_utility_cart() -> void:
	var cart = StaticBody3D.new()
	cart.name = "UtilityCart"
	add_child(cart)
	
	var base_mesh = BoxMesh.new()
	base_mesh.size = Vector3(1.2, 0.2, 0.8)
	var base_instance = MeshInstance3D.new()
	base_instance.mesh = base_mesh
	base_instance.material_override = _get_mat("metal_painted")
	cart.add_child(base_instance)
	
	var wheel_mesh = SphereMesh.new()
	wheel_mesh.radius = 0.15
	for i in range(4):
		var wheel_instance = MeshInstance3D.new()
		wheel_instance.mesh = wheel_mesh
		wheel_instance.material_override = _get_mat("metal_rusty")
		wheel_instance.transform.origin.x = -0.6 if i % 2 == 0 else 0.6
		wheel_instance.transform.origin.z = -0.4 if i < 2 else 0.4
		cart.add_child(wheel_instance)
	
	_place_cover_prop(cart)

func _create_tapered_box_mesh(size: Vector3) -> ArrayMesh:
	var mesh = ArrayMesh.new()
	var array = []
	
	var vertices = [
		Vector3(-size.x/2, size.y, size.z/2),
		Vector3(size.x/2, size.y, size.z/2),
		Vector3(size.x/2, size.y, -size.z/2),
		Vector3(-size.x/2, size.y, -size.z/2),
		Vector3(-size.x/2, 0, size.z/2),
		Vector3(size.x/2, 0, size.z/2),
		Vector3(size.x/2, 0, -size.z/2),
		Vector3(-size.x/2, 0, -size.z/2)
	]
	
	var quads = [
		0, 1, 2, 3,
		7, 6, 5, 4,
		0, 4, 5, 1,
		1, 5, 6, 2,
		2, 6, 7, 3,
		3, 7, 4, 0
	]
	var indices = []
	for q in range(0, quads.size(), 4):
		indices.append_array([quads[q], quads[q + 1], quads[q + 2], quads[q], quads[q + 2], quads[q + 3]])
	
	array.resize(Mesh.ARRAY_MAX)
	array[Mesh.ARRAY_VERTEX] = PackedVector3Array(vertices)
	array[Mesh.ARRAY_INDEX] = PackedInt32Array(indices)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, array)
	return mesh

func _place_cover_prop(prop: StaticBody3D) -> void:
	while true:
		var x = rng.randf_range(-50, 50)
		var z = rng.randf_range(30, 55)
		if abs(x) > 15 and not _is_within_spawn_zone(x, z):
			prop.transform.origin = Vector3(x, 0, z)
			break
	
	prop.add_to_group("cover")

func _is_within_spawn_zone(x: float, z: float) -> bool:
	return (x >= -4 and x <= 4 and z >= 0 and z <= 8)
