## Autoload this script as OvercastDrones in the project settings.

extends Node3D

@export var drone_model: PackedScene
@export var spawn_interval: float = 2.0
@export var drone_count: int = 10

static var next_spawn_time: float = 0.0

func _ready() -> void:
	if not InputMap.has_action("fire"):
		InputMap.add_action("fire")
	var fire_event := InputEventMouseButton.new()
	fire_event.button_index = MOUSE_BUTTON_LEFT
	if not InputMap.action_has_event("fire", fire_event):
		InputMap.action_add_event("fire", fire_event)

func _process(delta: float) -> void:
	if get_tree().get_frame_mod() == 0:
		next_spawn_time -= delta
		if next_spawn_time <= 0.0:
			spawn_drone()
			next_spawn_time = spawn_interval

func spawn_drone() -> void:
	if drone_count <= 0:
		return

	var drone := drone_model.instantiate() as Node3D
	add_child(drone)
	drone.group_add("overcast_drones")

	var position := Vector3(randf() * 10.0 - 5.0, randf() * 2.0 + 1.0, randf() * 10.0 - 5.0)
	drone.global_transform.origin = position

	var animation_player := drone.get_node("AnimationPlayer")
	if animation_player:
		animation_player.play("fly")

	drone_count -= 1
