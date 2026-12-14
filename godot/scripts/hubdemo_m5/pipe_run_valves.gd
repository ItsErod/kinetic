extends Node3D

@export var length: float = 8.0
@export var pipe_radii: Array = [0.06, 0.1, 0.15]
@export var bracket_distance: float = 2.0
@export var flange_distance: float = 2.5

var rng: RandomNumberGenerator

func _ready():
	rng = RandomNumberGenerator.new()
	rng.seed = 1234

	var materials = _create_materials()

	for i in range(3):
		var pipe_radius = pipe_radii[i]
		var pipe_mesh = CylinderMesh.new()
		pipe_mesh.radius = pipe_radius
		pipe_mesh.height = length
		var pipe_instance = MeshInstance3D.new()
		pipe_instance.mesh = pipe_mesh
		pipe_instance.material_override = materials[i]
		add_child(pipe_instance)

		for j in range(floor(length / bracket_distance)):
			var bracket_mesh = BoxMesh.new()
			bracket_mesh.size = Vector3(0.1, 0.2, pipe_radius * 2)
			var bracket_instance = MeshInstance3D.new()
			bracket_instance.mesh = bracket_mesh
			bracket_instance.material_override = materials[i]
			bracket_instance.transform.origin.y = j * bracket_distance
			pipe_instance.add_child(bracket_instance)

		for k in range(floor(length / flange_distance)):
			var flange_mesh = CylinderMesh.new()
			flange_mesh.radius = pipe_radius * 0.5
			flange_mesh.height = 0.1
			var flange_instance = MeshInstance3D.new()
			flange_instance.mesh = flange_mesh
			flange_instance.material_override = materials[i]
			flange_instance.transform.origin.y = k * flange_distance
			pipe_instance.add_child(flange_instance)

		if i == 2:
			var valve_mesh = TorusMesh.new()
			valve_mesh.major_radius = pipe_radius
			valve_mesh.minor_radius = 0.1
			var valve_instance = MeshInstance3D.new()
			valve_instance.mesh = valve_mesh
			valve_instance.material_override = materials[3]
			valve_instance.transform.origin.y = length - 0.6
			add_child(valve_instance)

func _create_materials() -> Array:
	var materials = []
	for i in range(4):
		var mat = StandardMaterial3D.new()
		mat.roughness = rng.randf_range(0.6, 0.9)
		if i < 3:
			mat.albedo_color = Color(0.5, 0.5, 0.5)
		else:
			mat.albedo_color = Color(0.55, 0.16, 0.13)
		materials.append(mat)
	return materials
