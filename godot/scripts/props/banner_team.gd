## Autoload this script as "BannerTeam" in the project settings.

extends StaticBody3D

@export var team_color: Color = Color(1.0, 0.25, 0.2) # Default to red

@onready var mesh_instance: MeshInstance3D = $Mesh
@onready var collision_shape: CollisionShape3D = $CollisionShape

func _ready() -> void:
	add_to_group("banner")
	
	if mesh_instance.is_valid():
		mesh_instance.material_override.albedo_color = team_color
	
	if collision_shape.is_valid():
		var box_shape := BoxShape3D.new()
		box_shape.size = Vector3(2, 1, 0.5)
		collision_shape.shape = box_shape
