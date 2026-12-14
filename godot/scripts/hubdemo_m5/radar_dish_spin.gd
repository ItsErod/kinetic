extends Node3D

@export var rpm: float = 8.0
@export var blink_interval: float = 1.5

var rng = RandomNumberGenerator.new()

func _ready():
	rng.seed = 1234
	add_to_group("hubdemo_props")
	
	# Base
	var base_mesh = BoxMesh.new()
	base_mesh.size = Vector3(2, 0.5, 1)
	var base_material = StandardMaterial3D.new()
	base_material.albedo_color = Color(0.4, 0.4, 0.4)
	base_material.metallic = 0.6
	var base_instance = MeshInstance3D.new()
	base_instance.mesh = base_mesh
	base_instance.material_override = base_material
	add_child(base_instance)
	
	# Mast
	var mast_mesh = CylinderMesh.new()
	mast_mesh.radius = 0.1
	mast_mesh.height = 2
	var mast_material = StandardMaterial3D.new()
	mast_material.albedo_color = Color(0.5, 0.5, 0.5)
	mast_material.metallic = 0.7
	var mast_instance = MeshInstance3D.new()
	mast_instance.mesh = mast_mesh
	mast_instance.material_override = mast_material
	mast_instance.position.y = 0.25
	add_child(mast_instance)
	
	# Dish
	var dish_mesh = SphereMesh.new()
	dish_mesh.radius = 1
	dish_mesh.radial_segments = 32
	dish_mesh.height_segments = 16
	var dish_material = StandardMaterial3D.new()
	dish_material.albedo_color = Color(0.2, 0.2, 0.2)
	dish_material.metallic = 0.8
	var dish_instance = MeshInstance3D.new()
	dish_instance.mesh = dish_mesh
	dish_instance.material_override = dish_material
	dish_instance.scale.y = 0.3
	dish_instance.rotation_degrees.x = -20
	dish_instance.position.y = 2.5
	add_child(dish_instance)
	
	# Feed Horn
	var horn_mesh = CylinderMesh.new()
	horn_mesh.radius = 0.15
	horn_mesh.height = 0.5
	var horn_material = StandardMaterial3D.new()
	horn_material.albedo_color = Color(0.3, 0.3, 0.3)
	horn_material.metallic = 0.7
	var horn_instance = MeshInstance3D.new()
	horn_instance.mesh = horn_mesh
	horn_instance.material_override = horn_material
	horn_instance.position.y = 2.75
	add_child(horn_instance)
	
	# Obstruction Light
	var light_mesh = CapsuleMesh.new()
	light_mesh.radius = 0.1
	light_mesh.height = 0.2
	var light_material = StandardMaterial3D.new()
	light_material.albedo_color = Color(0.55, 0.16, 0.13)
	light_material.metallic = 0.8
	var light_instance = MeshInstance3D.new()
	light_instance.mesh = light_mesh
	light_instance.material_override = light_material
	light_instance.position.y = 3.0
	add_child(light_instance)
	
	# Blinking Light Logic
	var light_timer = Timer.new()
	light_timer.wait_time = blink_interval
	light_timer.one_shot = false
	add_child(light_timer)
	light_timer.timeout.connect(_toggle_light)
	light_timer.start()
	
	# Rotation Logic
	var rotation_timer = Timer.new()
	rotation_timer.wait_time = 1.0 / (rpm * 60)
	rotation_timer.one_shot = false
	add_child(rotation_timer)
	rotation_timer.timeout.connect(_rotate_dish)
	rotation_timer.start()

func _toggle_light():
	var light_instance = get_child(5) as MeshInstance3D
	if light_instance.material_override.albedo_color.a == 1.0:
		light_instance.material_override.albedo_color.a = 0.5
	else:
		light_instance.material_override.albedo_color.a = 1.0

func _rotate_dish():
	var dish_instance = get_child(3) as MeshInstance3D
	dish_instance.rotation_degrees.y += rpm / 60.0
