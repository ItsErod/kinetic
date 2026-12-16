extends MeshInstance3D
## Creates a blue team banner prop with static mesh and team color.

@onready var material := StandardMaterial3D.new()

func _ready() -> void:
	# Create the banner mesh
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(0.5, 1.0, 0.1)
	box_mesh.centered = true
	
	# Set up the material with blue team color
	material.albedo_color = Color(0.25, 0.55, 1.0, 1.0)
	material.roughness = 0.8
	material.metallic = 0.2
	
	# Apply mesh and material to the node
	mesh = box_mesh
	material_override = material
	
	# Group the banner under "banners"
	add_to_group("banners")
