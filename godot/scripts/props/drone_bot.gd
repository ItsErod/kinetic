extends RigidBody3D

@export var speed: float = 10.0
@export var direction: Vector3 = Vector3.UP

func _ready():
	add_to_group("drone")
	
	# Ensure input actions are registered
	if not InputMap.has_action("move_forward"):
		InputMap.add_action("move_forward")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_W
		InputMap.action_add_event("move_forward", ev)
	
	if not InputMap.has_action("move_back"):
		InputMap.add_action("move_back")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_S
		InputMap.action_add_event("move_back", ev)
	
	if not InputMap.has_action("move_left"):
		InputMap.add_action("move_left")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_A
		InputMap.action_add_event("move_left", ev)
	
	if not InputMap.has_action("move_right"):
		InputMap.add_action("move_right")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_D
		InputMap.action_add_event("move_right", ev)

func _physics_process(delta: float):
	var velocity = Vector3.ZERO
	
	if Input.is_action_pressed("move_forward"):
		velocity += direction
	if Input.is_action_pressed("move_back"):
		velocity -= direction
	if Input.is_action_pressed("move_left"):
		velocity += Vector3.LEFT.cross(direction).normalized()
	if Input.is_action_pressed("move_right"):
		velocity += Vector3.RIGHT.cross(direction).normalized()
	
	velocity = velocity.normalized() * speed
	linear_velocity = velocity

func _on_DroneBot_collision_enter(collision: KinematicCollision3D):
	var player = collision.collider.get_group("player")
	if player:
		print("Drone hit the player!")
