extends Node3D

## WallrunDetection class that detects when the player is near a wall and can initiate a wallrun.
## Emits a signal when a wallrun is possible.

signal wallrun_possible

@export var wall_check_distance: float = 0.5
@export var wall_check_radius: float = 0.1
@export var wallrun_detection_threshold: float = 0.8

@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var raycast: RayCast3D = $RayCast3D

func _ready() -> void:
	raycast.collision_mask = PhysicsLayer.WALL
	raycast.cast_to = Vector3.ZERO
	raycast.queue_free()

func _process(delta: float) -> void:
	if not raycast.is_queued():
		raycast.queue_raycast()
	
	if raycast.is_colliding():
		var collision_point := raycast.get_collision_point()
		var direction_to_wall := (collision_point - global_transform.origin).normalized()
		var dot_product := abs(direction_to_wall.dot(global_transform.basis.z))
		
		if dot_product > wallrun_detection_threshold:
			emit_signal("wallrun_possible")

func check_for_wall() -> bool:
	raycast.queue_raycast()
	return raycast.is_colliding()
