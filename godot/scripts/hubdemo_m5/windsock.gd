extends Node3D

@export var pole_height: float = 4.0
@export var windsock_length: float = 3.0
@export var sections_count: int = 5
@export var swing_range: float = 50.0
@export var lag_factor: float = 0.1

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var swing_angle: float = 0.0
var time_offset: float = 0.0

func _ready():
	rng.seed = 1234
	add_to_group("hubdemo_props")
	
	# Create the pole
	var pole = MeshInstance3D.new()
	pole.mesh = CylinderMesh.new()
	pole.mesh.radius = 0.1
	pole.mesh.height = pole_height
	pole.material_override = create_material(Color(0.3, 0.3, 0.3))
	add_child(pole)
	
	# Create the windsock
	var pivot = Node3D.new()
	pivot.position.y = pole_height
	add_child(pivot)
	
	for i in range(sections_count):
		var section = MeshInstance3D.new()
		section.mesh = CylinderMesh.new()
		section.mesh.radius_top = 0.1 - i * 0.02
		section.mesh.radius_bottom = 0.1 - (i + 1) * 0.02
		section.mesh.height = windsock_length / sections_count
		if i % 2 == 0:
			section.material_override = create_material(Color(0.75, 0.38, 0.15))
		else:
			section.material_override = create_material(Color(0.9, 0.9, 0.9))
		section.position.y = i * (windsock_length / sections_count)
		pivot.add_child(section)

func _process(delta: float):
	time_offset += delta
	swing_angle = sin(time_offset) * swing_range
	
	var current_angle = 0.0
	for i in range(sections_count):
		var section = get_child(i + 1) as MeshInstance3D
		section.rotation.y = current_angle
		current_angle += swing_angle * lag_factor

func create_material(color: Color) -> StandardMaterial3D:
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.75 + rng.randf() * 0.15
	mat.metallic = 0.0
	mat.emission_strength = 0.5
	return mat
