extends Node3D

## Autoload this script under the name "dripping_pipe_effect" in project settings.

@export var pipe_color: Color = Color(0.5, 0.5, 0.5)
@export var drip_rate: float = 1.0

var next_drip_time: float = 0.0
var mesh_instance: MeshInstance3D

func _ready():
	# Create a simple pipe mesh
	var cylinder = CylinderMesh.new()
	cylinder.radius = 0.1
	cylinder.height = 2.0
	cylinder.rings = 8
	cylinder.radial_segments = 16

	# Create a material for the pipe
	var material = StandardMaterial3D.new()
	material.albedo_color = pipe_color

	# Create the mesh instance and add it to the scene
	mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = cylinder
	mesh_instance.material_override = material
	add_child(mesh_instance)

	# Add to group for easy reference
	add_to_group("hub_dripping_pipes")

func _process(delta: float):
	if get_tree().get_frame_time() >= next_drip_time:
		drop_drip()
		next_drip_time = get_tree().get_frame_time() + drip_rate

func drop_drip():
	# Create a simple sphere mesh for the drip
	var sphere = SphereMesh.new()
	sphere.radius = 0.05

	# Create a material for the drip
	var material = StandardMaterial3D.new()
	material.albedo_color = pipe_color

	# Create the mesh instance for the drip
	var drip_instance = MeshInstance3D.new()
	drip_instance.mesh = sphere
	drip_instance.material_override = material

	# Position the drip at the bottom of the pipe
	drip_instance.transform.origin = Vector3(0, -1.0, 0)

	# Add the drip to the scene
	add_child(drip_instance)

	# Optionally, add physics to make it fall
	var rigid_body = RigidBody3D.new()
	rigid_body.shape = SphereShape3D.new()
	rigid_body.shape.radius = 0.05
	rigid_body.mass = 1.0
	drip_instance.add_child(rigid_body)
