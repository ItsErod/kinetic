extends MeshInstance3D
## Creates a cover prop for the hub area with realistic textures and group membership.

@export var cover_material: StandardMaterial3D = null

func _ready() -> void:
	# Create the cover mesh
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.0, 1.0, 0.2)
	mesh.centered = true
	self.mesh = mesh
	
	# Set up material if not assigned
	if cover_material == null:
		cover_material = StandardMaterial3D.new()
		cover_material.albedo_color = Color(0.4, 0.3, 0.2)
		cover_material.roughness = 0.8
		cover_material.metallic = 0.1
	
	self.material_override = cover_material
	
	# Add to group
	add_to_group("hub_covers")
	
	# Set up physics
	self.physics_material_override = PhysicsMaterial.new()
	self.physics_material_override.friction = 0.5
	self.physics_material_override.bounce = 0.1


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_TAB and event.pressed:
		# Toggle cover state or trigger interaction
		if has_method("on_cover_interact"):
			call("on_cover_interact")
