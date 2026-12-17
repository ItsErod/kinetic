extends Node3D

## Autoload this script as HubRacksProp in the project settings.

@onready var red_rack: MeshInstance3D = MeshInstance3D.new()
@onready var blue_rack: MeshInstance3D = MeshInstance3D.new()

func _ready() -> void:
	# Load industrial rack mesh
	var rack_mesh := load("res://path/to/industrial_rack.mesh")
	
	# Set up red rack
	red_rack.mesh = rack_mesh
	var red_material := StandardMaterial3D.new()
	red_material.albedo_color = Color(1.0, 0.25, 0.2)
	red_material.emission_enabled = true
	red_material.emission_color = Color(1.0, 0.25, 0.2)
	red_rack.material_override = red_material
	add_child(red_rack)
	
	# Set up blue rack
	blue_rack.mesh = rack_mesh
	var blue_material := StandardMaterial3D.new()
	blue_material.albedo_color = Color(0.25, 0.55, 1.0)
	blue_material.emission_enabled = true
	blue_material.emission_color = Color(0.25, 0.55, 1.0)
	blue_rack.material_override = blue_material
	add_child(blue_rack)
	
	# Position racks
	red_rack.transform.origin = Vector3(-2, 0, 0)
	blue_rack.transform.origin = Vector3(2, 0, 0)
