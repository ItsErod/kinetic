extends Node3D

@export var board_width: float = 1.4
@export var board_height: float = 0.9
@export var paper_size_min: Vector3 = Vector3(0.1, 0.05, 0.02)
@export var paper_size_max: Vector3 = Vector3(0.15, 0.07, 0.03)
@export var pin_radius: float = 0.01
@export var num_papers: int = 8

var rng: RandomNumberGenerator

func _ready():
	rng = RandomNumberGenerator.new()
	rng.seed = 1234

	add_to_group("hubdemo_props")

	# Create the notice board
	var board_mesh = BoxMesh.new()
	board_mesh.size = Vector3(board_width, board_height, 0.01)
	var board_material = StandardMaterial3D.new()
	board_material.albedo_color = Color(0.8, 0.4, 0.2)  # Cork-brown
	board_material.metallic = 0.1
	board_material.roughness = 0.85
	var board_instance = MeshInstance3D.new()
	board_instance.mesh = board_mesh
	board_instance.material_override = board_material
	add_child(board_instance)

	# Create the frame
	var frame_mesh = BoxMesh.new()
	frame_mesh.size = Vector3(board_width + 0.1, board_height + 0.1, 0.02)
	var frame_material = StandardMaterial3D.new()
	frame_material.albedo_color = Color(0.4, 0.2, 0.1)  # Dark wood
	frame_material.metallic = 0.3
	frame_material.roughness = 0.75
	var frame_instance = MeshInstance3D.new()
	frame_instance.mesh = frame_mesh
	frame_instance.material_override = frame_material
	frame_instance.position.z = 0.015
	add_child(frame_instance)

	# Create the papers and pins
	for i in range(num_papers):
		var paper_mesh = BoxMesh.new()
		paper_mesh.size = Vector3(
			rng.randf_range(paper_size_min.x, paper_size_max.x),
			rng.randf_range(paper_size_min.y, paper_size_max.y),
			paper_size_min.z
		)
		var paper_material = StandardMaterial3D.new()
		paper_material.albedo_color = Color(0.9, 0.9, 0.9)  # Off-white
		paper_material.metallic = 0.1
		paper_material.roughness = 0.85
		var paper_instance = MeshInstance3D.new()
		paper_instance.mesh = paper_mesh
		paper_instance.material_override = paper_material

		var pin_mesh = SphereMesh.new()
		pin_mesh.radius = pin_radius
		var pin_material = StandardMaterial3D.new()
		if i % 2 == 0:
			pin_material.albedo_color = Color(0.55, 0.16, 0.13)  # Red
		else:
			pin_material.albedo_color = Color(0.16, 0.3, 0.52)  # Blue
		pin_material.metallic = 0.1
		pin_material.roughness = 0.85
		var pin_instance = MeshInstance3D.new()
		pin_instance.mesh = pin_mesh
		pin_instance.material_override = pin_material

		var angle = rng.randf() * 2.0 * PI
		var radius = 0.5 * min(board_width, board_height)
		paper_instance.position.x = radius * cos(angle)
		paper_instance.position.y = radius * sin(angle)
		paper_instance.rotation_degrees.z = rng.randf_range(-5, 5)

		add_child(paper_instance)
		pin_instance.position = paper_instance.position
		pin_instance.position.z += 0.015 + pin_radius
		add_child(pin_instance)

		var label = Label3D.new()
		label.text = ["DUTY ROSTER", "RANGE CLOSED 0600", "KESTREL 2 - YARD", "NO SMOKING", "LOST: BLUE MUG"][i % 5]
		label.color = Color(0.1, 0.1, 0.1)  # Near black
		label.font_size = 0.05
		paper_instance.add_child(label)
