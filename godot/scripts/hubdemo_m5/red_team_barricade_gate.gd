## Autoload this script as RedTeamBarricadeGate in the project settings.

extends Node3D

@export var gate_color: Color = Color(1.0, 0.25, 0.2)
@export var gate_height: float = 3.0

@onready var mesh_instance: MeshInstance3D = MeshInstance3D.new()
@onready var collision_shape: CollisionShape3D = CollisionShape3D.new()

func _ready() -> void:
	# Create the box mesh for the barricade gate
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(2.0, gate_height, 1.0)
	
	# Assign the mesh to the MeshInstance3D
	mesh_instance.mesh = box_mesh
	
	# Set the material color of the mesh
	var standard_material := StandardMaterial3D.new()
	standard_material.albedo_color = gate_color
	mesh_instance.material_override = standard_material
	
	# Add the mesh instance to the scene
	add_child(mesh_instance)
	
	# Create a collision shape for the barricade gate
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(2.0, gate_height, 1.0)
	collision_shape.shape = box_shape
	
	# Add the collision shape to the scene
	add_child(collision_shape)
	
	# Position the barricade gate in the hub demo
	transform.origin = Vector3(0.0, gate_height / 2, 0.0)
	
	# Connect signals for player interaction
	var player := get_tree().get_first_node_in_group("player")
	if player:
		player.connect("input_action", Callable(_on_player_input_action))

func _on_player_input_action(action: String) -> void:
	if action == "tablet":
		# Handle tablet interaction
		print("Red Team Barricade Gate interacted with tablet")
