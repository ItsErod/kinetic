## Blue Team Flag Stand
## Autoload this script as "BlueTeamFlagStand" in the project settings.

extends Node3D

@export var stand_color: Color = Color(0.25, 0.55, 1.0) # Blue accent
@export var stand_height: float = 2.0

@onready var mesh_instance: MeshInstance3D
@onready var collision_shape: CollisionShape3D

func _ready() -> void:
	# Create the flag stand mesh
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(1.0, stand_height, 1.0)
	
	# Create the mesh instance
	mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = box_mesh
	
	# Create the collision shape
	collision_shape = CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(1.0, stand_height, 1.0)
	collision_shape.shape = box_shape
	
	# Add the mesh instance and collision shape to this node
	add_child(mesh_instance)
	add_child(collision_shape)
	
	# Set the material color
	var material := StandardMaterial3D.new()
	material.albedo_color = stand_color
	mesh_instance.material_override = material
	
	# Position the flag stand in the hub demo
	transform.origin = Vector3(0.0, stand_height / 2, 0.0)
