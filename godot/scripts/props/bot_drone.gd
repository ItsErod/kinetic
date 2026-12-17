## Autoload this script as BotDrone

extends CharacterBody3D

@export var glow_color: Color = Color(0.25, 0.55, 1.0)
@export var glow_strength: float = 2.0

func _ready() -> void:
	# Create a collision shape
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(1, 0.5, 1)
	
	var collision := CollisionShape3D.new()
	collision.shape = box_shape
	add_child(collision)
	
	# Create a mesh instance
	var mesh := MeshInstance3D.new()
	var primitive := BoxMesh.new()
	primitive.size = Vector3(1, 0.5, 1)
	mesh.mesh = primitive
	add_child(mesh)
	
	# Create a material with glow effect
	var material := StandardMaterial3D.new()
	material.emission_color = glow_color
	material.emission_strength = glow_strength
	material.features |= StandardMaterial3D.FEATURE_EMISSION
	
	mesh.material_override = material
	
	# Add to group
	add_to_group("bot_drone")
