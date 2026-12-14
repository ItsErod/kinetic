extends CanvasLayer

@export var layer = 120
@onready var performance = Performance.get_singleton()

var visible = false

func _ready() -> void:
	visible = false
	var panel_container = PanelContainer.new()
	panel_container.size_flags_horizontal = SIZE_EXPAND_FILL
	panel_container.size_flags_vertical = SIZE_EXPAND_FILL
	add_child(panel_container)
	
	var label = Label.new()
	label.text = "FPS: 0\nFrame Time: 0 ms\nPhysics Time: 0 ms\nDraw Calls: 0\nObjects in Frame: 0\nStatic Memory: 0 MB\nNode Count: 0"
	label.rect_min_size = Vector2(200, 200)
	label.add_theme_font_size_override("font_size", 14)
	panel_container.add_child(label)
	
	set_process(true)

func _unhandled_input(event) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_F3:
		visible = not visible
		self.visible = visible

func _process(delta) -> void:
	if visible:
		var fps = performance.get_time_fps()
		var frame_time = performance.get_time_process() * 1000
		var physics_time = performance.get_time_physics_process() * 1000
		var draw_calls = performance.get_render_total_draw_call_count_in_frame()
		var objects_in_frame = performance.get_object_count_in_group("_frame")
		var static_memory = performance.get_memory_static() / (1024 * 1024)
		var node_count = get_tree().get_node_count()
		
		var label = get_child(0).get_child(0) as Label
		label.text = "FPS: $fps\nFrame Time: ${frame_time:.2f} ms\nPhysics Time: ${physics_time:.2f} ms\nDraw Calls: $draw_calls\nObjects in Frame: $objects_in_frame\nStatic Memory: ${static_memory:.2f} MB\nNode Count: $node_count"
