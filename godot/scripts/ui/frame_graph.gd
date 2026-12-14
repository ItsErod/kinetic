extends CanvasLayer
@group("frame_graph")

@onready var graph_width = 200
@onready var graph_height = 100
@onready var bar_width = 1
@onready var max_frame_time = 50.0
@onready var threshold_16_7 = 16.7
@onready var threshold_33_3 = 33.3

var frames: Array[float] = []
var is_visible = false

func _ready() -> void:
	if not InputMap.has_action("frame_graph"):
		InputMap.add_action("frame_graph")
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_F4
	if not InputMap.action_has_event("frame_graph", ev):
		InputMap.action_add_event("frame_graph", ev)
	set_process(false)

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("frame_graph"):
		is_visible = not is_visible
		set_process(is_visible)

	if is_visible:
		frames.append(delta * 1000.0)
		while frames.size() > 120:
			frames.pop_front()

func _draw() -> void:
	if not is_visible or frames.size() == 0:
		return

	var avg = 0.0
	for frame in frames:
		avg += frame
	avg /= frames.size()

	var sorted_frames = frames.duplicate(true).sort()
	var p95 = sorted_frames[int(sorted_frames.size() * 0.95)]
	var worst = sorted_frames[sorted_frames.size() - 1]

	draw_rect(Rect2(0, 0, graph_width, graph_height), Color(0.06, 0.07, 0.09, 0.85))

	for i in range(frames.size()):
		var frame_time = min(frames[i], max_frame_time)
		var bar_height = (graph_height * frame_time) / max_frame_time
		var color = if frame_time < threshold_16_7: Color.GREEN else if frame_time < threshold_33_3: Color.YELLOW else Color.RED
		draw_rect(Rect2(i * bar_width, graph_height - bar_height, bar_width, bar_height), color)

	draw_line(Vector2(0, graph_height * threshold_16_7 / max_frame_time), Vector2(graph_width, graph_height * threshold_16_7 / max_frame_time), Color.WHITE)
	draw_line(Vector2(0, graph_height * threshold_33_3 / max_frame_time), Vector2(graph_width, graph_height * threshold_33_3 / max_frame_time), Color.WHITE)

	draw_string(get_font("default", "Fonts/Default"), Vector2(2, 14), "avg %.1f ms" % avg, Color(0.8, 0.8, 0.8))
	draw_string(get_font("default", "Fonts/Default"), Vector2(2, 28), "p95 %.1f ms" % p95, Color(0.8, 0.8, 0.8))
	draw_string(get_font("default", "Fonts/Default"), Vector2(2, 42), "worst %.0f ms" % worst, Color(0.8, 0.8, 0.8))

func get_stats() -> Dictionary:
	var stats = {}
	if frames.size() > 0:
		var avg = 0.0
		for frame in frames:
			avg += frame
		avg /= frames.size()

		var sorted_frames = frames.duplicate(true).sort()
		var p95 = sorted_frames[int(sorted_frames.size() * 0.95)]
		var worst = sorted_frames[sorted_frames.size() - 1]

		stats["avg"] = avg
		stats["p95"] = p95
		stats["worst"] = worst

	return stats
