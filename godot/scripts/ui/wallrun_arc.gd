extends CanvasLayer
## Wall run time arc: a ring around the crosshair that fills while wall running
## and shifts from blue to red as the wall run nears its max time.

const Tuning = preload("res://scripts/tuning.gd")

var wall_run_max_time: float = Tuning.WALL_RUN_MAX
var player_node: Node = null
var wall_running := false
var wall_run_timer := 0.0
var _canvas: Control = null

func _ready() -> void:
	layer = 21
	add_to_group("wallrun_arc")
	_canvas = Control.new()
	_canvas.name = "ArcCanvas"
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_on_canvas_draw)
	add_child(_canvas)
	_find_player.call_deferred()

func _find_player() -> void:
	if not is_inside_tree():
		return
	player_node = get_tree().get_first_node_in_group("player")
	if player_node == null:
		return
	if player_node.has_signal("wall_run_started"):
		player_node.connect("wall_run_started", _on_wall_run_started)
	if player_node.has_signal("wall_run_ended"):
		player_node.connect("wall_run_ended", _on_wall_run_ended)
	player_node.tree_exited.connect(_on_player_exit)

func _on_player_exit() -> void:
	player_node = null
	wall_running = false
	wall_run_timer = 0.0

func _on_wall_run_started(_runner, _side) -> void:
	wall_running = true
	wall_run_timer = 0.0

func _on_wall_run_ended(_runner, _meters) -> void:
	wall_running = false
	wall_run_timer = 0.0
	if _canvas != null:
		_canvas.queue_redraw()

func _process(delta: float) -> void:
	if not wall_running:
		return
	wall_run_timer = minf(wall_run_timer + delta, wall_run_max_time)
	if _canvas != null:
		_canvas.queue_redraw()

func is_active() -> bool:
	return wall_running

func _on_canvas_draw() -> void:
	if not wall_running or _canvas == null or wall_run_max_time <= 0.0:
		return
	var center: Vector2 = _canvas.get_viewport_rect().size * 0.5
	var radius := 46.0
	var frac: float = clampf(wall_run_timer / wall_run_max_time, 0.0, 1.0)
	var start_angle := deg_to_rad(-90.0)
	var end_angle: float = start_angle + TAU * frac
	var color := Color(0.25, 0.55, 1.0)
	if frac > 0.7:
		color = color.lerp(Color(1.0, 0.25, 0.2), (frac - 0.7) / 0.3)
	if frac > 0.0:
		_canvas.draw_arc(center, radius, start_angle, end_angle, 64, color, 3.0, true)
