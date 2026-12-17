## Autoload this script as "WallrunArcEffect" in the project settings.

extends Node3D

@export var arc_mesh: MeshInstance3D
@export var duration: float = 0.5

var start_position: Vector3
var end_position: Vector3
var elapsed_time: float = 0.0

func _ready():
	if not InputMap.has_action("wallrun"):
		InputMap.add_action("wallrun")
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_E
	if not InputMap.action_has_event("wallrun", ev):
		InputMap.action_add_event("wallrun", ev)

func _process(delta: float):
	if elapsed_time > 0:
		elapsed_time -= delta
		update_arc_position()
	else:
		queue_free()

func update_arc_position():
	var t = elapsed_time / duration
	var position = start_position.lerp(end_position, t)
	self.position = position

func show_wallrun_arc(start: Vector3, end: Vector3):
	start_position = start
	end_position = end
	elapsed_time = duration
	self.position = start_position
	self.visible = true

func _input(event):
	if event.is_action_pressed("wallrun"):
		var player = get_tree().get_first_node_in_group("player")
		if player:
			var start_pos = player.global_transform.origin
			var end_pos = start_pos + Vector3.UP * 5.0
			show_wallrun_arc(start_pos, end_pos)
