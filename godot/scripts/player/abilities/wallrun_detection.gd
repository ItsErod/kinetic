extends Node3D

## WallrunDetection class that detects when the player is near a wall and can initiate a wallrun.
## Emits a signal when a wallrun is possible.

signal wallrun_possible

@export var wall_check_distance: float = 0.5
@export var wall_check_radius: float = 0.1
@export var wallrun_detection_threshold: float = 0.8

var raycast: RayCast3D = null

func _ready() -> void:
	raycast = RayCast3D.new()
	raycast.target_position = Vector3(0.0, 0.0, -wall_check_distance)
	add_child(raycast)

func _process(_delta: float) -> void:
	if raycast == null:
		return
	raycast.force_raycast_update()

	if raycast.is_colliding():
		var collider := raycast.get_collider()
		if collider is Node and not (collider as Node).is_in_group("wallrun"):
			return
		var collision_point := raycast.get_collision_point()
		var direction_to_wall := (collision_point - global_transform.origin).normalized()
		var dot_product: float = absf(direction_to_wall.dot(global_transform.basis.z))

		if dot_product > wallrun_detection_threshold:
			wallrun_possible.emit()

func check_for_wall() -> bool:
	if raycast == null:
		return false
	raycast.force_raycast_update()
	return raycast.is_colliding()
