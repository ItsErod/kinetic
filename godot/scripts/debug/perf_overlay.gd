extends CanvasLayer

var _label: Label

func _ready() -> void:
	layer = 120
	visible = false
	var panel_container = PanelContainer.new()
	panel_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(panel_container)

	_label = Label.new()
	_label.text = "FPS: 0\nFrame Time: 0 ms\nPhysics Time: 0 ms\nDraw Calls: 0\nObjects in Frame: 0\nStatic Memory: 0 MB\nNode Count: 0"
	_label.custom_minimum_size = Vector2(200, 200)
	_label.add_theme_font_size_override("font_size", 14)
	panel_container.add_child(_label)

	set_process(true)

func _unhandled_input(event) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_F3:
		visible = not visible

func _process(_delta) -> void:
	if not visible or _label == null:
		return
	var fps = Performance.get_monitor(Performance.TIME_FPS)
	var frame_time = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var physics_time = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var draw_calls = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var objects_in_frame = Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
	var static_memory = Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)
	var node_count = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)

	_label.text = "FPS: %d\nFrame Time: %.2f ms\nPhysics Time: %.2f ms\nDraw Calls: %d\nObjects in Frame: %d\nStatic Memory: %.2f MB\nNode Count: %d" % [
		int(fps), frame_time, physics_time, int(draw_calls), int(objects_in_frame), static_memory, int(node_count)]
