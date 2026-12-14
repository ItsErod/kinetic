extends CanvasLayer
@export var layer := 21
group_add("wallrun_arc")

const TUNING_PATH := "res://scripts/tuning.gd"
const WALL_RUN_MAX_DEFAULT := 1.7

var wall_run_max_time := WALL_RUN_MAX_DEFAULT
var player_node: Node3D = null
var wall_running := false
var wall_run_timer := 0.0

func _ready() -> void:
	set_layer(layer)
	_find_player()
	if ResourceLoader.exists(TUNING_PATH):
		var tuning := preload(TUNING_PATH)
		if "WALL_RUN_MAX" in tuning:
			wall_run_max_time = tuning.WALL_RUN_MAX

func _find_player() -> void:
	player_node = get_tree().get_first_node_in_group("player")
	if player_node != null:
		player_node.connect("tree_exited", self, "_on_player_exit")

func _on_player_exit() -> void:
	player_node = null

func _process(delta: float) -> void:
	if player_node == null:
		return
	
	if not player_node.has_method("abilities"):
		return
	
	for ability in player_node.abilities:
		if ability.has_property("running") and ability.running:
			wall_running = true
			wall_run_timer = min(wall_run_timer + delta, wall_run_max_time)
			queue_redraw()
			break
	else:
		wall_running = false
		wall_run_timer = 0.0

func is_active() -> bool:
	return wall_running

func _draw() -> void:
	if not wall_running:
		return
	
	var center_x := get_viewport_rect().size.x / 2
	var center_y := get_viewport_rect().size.y / 2
	var radius := 46.0
	var start_angle := deg2rad(90)
	var end_angle := start_angle - (360 * (wall_run_timer / wall_run_max_time))
	
	var color := Color(0.25, 0.55, 1.0)
	if wall_run_timer > wall_run_max_time * 0.7:
		color = lerp(color, Color(1.0, 0.25, 0.2), (wall_run_timer - wall_run_max_time * 0.7) / (wall_run_max_time * 0.3))
	
	draw_arc(Vector2(center_x, center_y), radius, start_angle, end_angle, 100, color)
