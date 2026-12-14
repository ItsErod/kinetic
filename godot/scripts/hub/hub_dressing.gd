extends Node3D
## Hub dressing: places positional props (doors, elevators, pickups, neon signs) around the hub.
## Each prop script is only instanced when it exists, so missing props are skipped quietly.
## Keeps the parkour lane (x -8 to 8, z -55 to -5) and range lane (x -10 to 10, z 30 to 58) clear.

const PLACEMENTS := [
	# path, position, yaw in degrees
	["res://scripts/props/door.gd", Vector3(-30.0, 0.0, 0.0), 90.0],
	["res://scripts/props/door.gd", Vector3(30.0, 0.0, 0.0), -90.0],
	["res://scripts/props/elevator.gd", Vector3(-45.0, 0.0, -30.0), 0.0],
	["res://scripts/props/elevator.gd", Vector3(45.0, 0.0, -30.0), 0.0],
	["res://scripts/props/pickup.gd", Vector3(-20.0, 0.0, 15.0), 0.0],
	["res://scripts/props/pickup.gd", Vector3(20.0, 0.0, 15.0), 0.0],
	["res://scripts/props/ammo_pickup.gd", Vector3(-16.0, 0.0, 40.0), 0.0],
	["res://scripts/props/health_pickup.gd", Vector3(16.0, 0.0, 40.0), 0.0],
	["res://scripts/props/neon_sign.gd", Vector3(-50.0, 4.0, 10.0), 90.0],
	["res://scripts/props/neon_sign.gd", Vector3(50.0, 4.0, 10.0), -90.0],
	["res://scripts/props/jump_pad.gd", Vector3(-25.0, 0.0, -20.0), 0.0],
	["res://scripts/props/jump_pad.gd", Vector3(25.0, 0.0, -20.0), 0.0],
	["res://scripts/props/zipline.gd", Vector3(-35.0, 0.0, 25.0), 0.0],
	["res://scripts/props/crate.gd", Vector3(-22.0, 0.0, -45.0), 0.0],
	["res://scripts/props/crate.gd", Vector3(22.0, 0.0, -45.0), 0.0],
]


func _ready() -> void:
	for entry in PLACEMENTS:
		var path: String = entry[0]
		if not ResourceLoader.exists(path):
			continue
		var script = load(path)
		if script == null:
			continue
		var prop = script.new()
		if not (prop is Node3D):
			if prop is Node:
				prop.queue_free()
			continue
		prop.name = path.get_file().get_basename().to_pascal_case()
		prop.position = entry[1]
		prop.rotation.y = deg_to_rad(entry[2])
		add_child(prop, true)
