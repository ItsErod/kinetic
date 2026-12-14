extends Node3D
## Place the prop at floor level. DroneMesh handles the hover and rotors.

const DroneMesh = preload("res://scripts/props/drone_mesh.gd")
const FLIGHT_HEIGHT := 1.65
const SLATE := Color("414d56")
const PAINT_ROUGHNESS := 0.85
const WORK_LIGHT_ENERGY := 0.12


func _ready() -> void:
	add_to_group("hub_drones")
	add_to_group("hub_props")

	var drone := DroneMesh.new()
	drone.position.y = FLIGHT_HEIGHT
	add_child(drone)

	# The cover, camera and rotor guards share the same steel finish.
	var cover := drone.find_child("Cover", true, false) as MeshInstance3D
	if cover != null:
		var steel := cover.material_override as StandardMaterial3D
		if steel != null:
			steel.albedo_color = SLATE
			steel.roughness = PAINT_ROUGHNESS

	var light := drone.find_child("WorkLight", true, false) as OmniLight3D
	if light != null:
		light.light_energy = WORK_LIGHT_ENERGY
