extends RigidBody3D

## A hovering pair with the origin on the floor between the drones.
const DroneMesh = preload("res://scripts/props/drone_mesh.gd")
const FLIGHT_HEIGHT := 1.65
const HALF_SPACING := 0.6
const BODY_HEIGHT := 0.14
const COLLISION_SIZE := Vector3(
	(DroneMesh.ROTOR_OFFSET.x + DroneMesh.RING_RADIUS) * 2.0,
	BODY_HEIGHT + DroneMesh.HOVER_HEIGHT * 2.0,
	(DroneMesh.ROTOR_OFFSET.z + DroneMesh.RING_RADIUS) * 2.0
)

@export var drone_texture: Texture2D


func _ready() -> void:
	add_to_group("hub_props")
	freeze = true

	var bounds := BoxShape3D.new()
	bounds.size = COLLISION_SIZE
	for x in [-HALF_SPACING, HALF_SPACING]:
		var center := Vector3(x, FLIGHT_HEIGHT, 0)
		var collision := CollisionShape3D.new()
		collision.shape = bounds
		collision.position = center
		add_child(collision)

		var drone := DroneMesh.new()
		drone.position = center
		add_child(drone)
		if drone_texture != null:
			var cover := drone.find_child("Cover", true, false) as MeshInstance3D
			if cover != null:
				var material := cover.material_override as StandardMaterial3D
				if material != null:
					material.albedo_color = Color.WHITE
					material.albedo_texture = drone_texture
