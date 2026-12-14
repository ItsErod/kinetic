extends CanvasLayer

var graph_width: float = 200.0
var graph_height: float = 100.0
var bar_width: float = 1.0
var max_frame_time: float = 50.0
var threshold_16_7: float = 16.7
var threshold_33_3: float = 33.3

var frames: Array[float] = []
var shown: bool = false
var canvas: Control = null

func _ready() -> void:
	add_to_group("frame_graph")
	layer = 50
	if not InputMap.has_action("frame_graph"):
		InputMap.add_action("frame_graph")
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_F4
	if not InputMap.action_has_event("frame_graph", ev):
		InputMap.action_add_event("frame_graph", ev)
	canvas = Control.new()
	canvas.name = "FrameGraphCanvas"
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.position = Vector2(8, 8)
	canvas.size = Vector2(graph_width, graph_height)
	canvas.visible = false
	canvas.draw.connect(_on_canvas_draw)
	add_child(canvas)

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("frame_graph"):
		shown = not shown
		if canvas != null:
			canvas.visible = shown

	frames.append(delta * 1000.0)
	while frames.size() > 120:
		frames.pop_front()

	if shown and canvas != null:
		canvas.queue_redraw()

func _on_canvas_draw() -> void:
	if not shown or frames.size() == 0 or canvas == null:
		return

	var stats: Dictionary = get_stats()
	var avg: float = stats["avg"]
	var p95: float = stats["p95"]
	var worst: float = stats["worst"]

	canvas.draw_rect(Rect2(0, 0, graph_width, graph_height), Color(0.06, 0.07, 0.09, 0.85))

	for i in range(frames.size()):
		var frame_time: float = minf(frames[i], max_frame_time)
		var bar_height: float = (graph_height * frame_time) / max_frame_time
		var color: Color = Color.RED
		if frame_time < threshold_16_7:
			color = Color.GREEN
		elif frame_time < threshold_33_3:
			color = Color.YELLOW
		canvas.draw_rect(Rect2(i * bar_width, graph_height - bar_height, bar_width, bar_height), color)

	var y16: float = graph_height - graph_height * threshold_16_7 / max_frame_time
	var y33: float = graph_height - graph_height * threshold_33_3 / max_frame_time
	canvas.draw_line(Vector2(0, y16), Vector2(graph_width, y16), Color.WHITE)
	canvas.draw_line(Vector2(0, y33), Vector2(graph_width, y33), Color.WHITE)

	var font: Font = ThemeDB.fallback_font
	if font == null:
		return
	var text_color := Color(0.8, 0.8, 0.8)
	canvas.draw_string(font, Vector2(2, 14), "avg %.1f ms" % avg, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, text_color)
	canvas.draw_string(font, Vector2(2, 28), "p95 %.1f ms" % p95, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, text_color)
	canvas.draw_string(font, Vector2(2, 42), "worst %.0f ms" % worst, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, text_color)

func get_stats() -> Dictionary:
	var stats = {}
	if frames.size() > 0:
		var avg: float = 0.0
		for frame in frames:
			avg += frame
		avg /= frames.size()

		var sorted_frames: Array[float] = frames.duplicate()
		sorted_frames.sort()
		var idx: int = mini(int(sorted_frames.size() * 0.95), sorted_frames.size() - 1)
		var p95: float = sorted_frames[idx]
		var worst: float = sorted_frames[sorted_frames.size() - 1]

		stats["avg"] = avg
		stats["p95"] = p95
		stats["worst"] = worst

	return stats
