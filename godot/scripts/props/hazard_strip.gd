extends Node3D

@export var strip_length: float = 10.0
@export var strip_width: float = 0.5
@export var texture_scale: Vector2 = Vector2(1.0, 1.0)

@onready var mesh_instance := MeshInstance3D.new()
@onready var material := StandardMaterial3D.new()

func _ready() -> void:
	# Create the mesh for the hazard strip
	var quad_mesh := PlaneMesh.new()
	quad_mesh.size = Vector2(strip_length, strip_width)
	
	mesh_instance.mesh = quad_mesh
	
	# Set up the material
	material.albedo_color = Color(1.0, 0.25, 0.2)  # Red accent color
	material.specular_shininess_enabled = true
	material.specular = 0.5
	material.metallic = 0.1
	
	# Assign the material to the mesh instance
	mesh_instance.material_override = material
	
	# Add the mesh instance as a child
	add_child(mesh_instance)
	
	# Position the hazard strip in the hub area
	position = Vector3(0.0, -strip_width / 2, 0.0)
	
	# Add this node to the 'hub_hazard_strips' group
	add_to_group("hub_hazard_strips")
