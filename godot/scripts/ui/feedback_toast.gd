extends CanvasLayer
## Feedback Toast UI element for KINETIC.

@export var TOAST_LAYER := 130
@export var TOAST_GROUP := "toast"
@export var FEEDBACK_CAPTURE_GROUP := "feedback_capture"

var toast_panel: PanelContainer = null
var toast_label: Label = null
var feedback_timer: Timer = null
var _tween: Tween = null

func _ready() -> void:
	layer = TOAST_LAYER
	add_to_group(TOAST_GROUP)

	# Create toast panel
	toast_panel = PanelContainer.new()
	toast_panel.custom_minimum_size = Vector2(200, 50)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.07, 0.09, 0.85)
	style.border_width_bottom = 2
	style.border_color = Color(0.25, 0.55, 1.0)
	toast_panel.add_theme_stylebox_override("panel", style)
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.position = Vector2(20, -60)
	toast_panel.modulate.a = 0.0
	add_child(toast_panel)

	# Create toast label
	toast_label = Label.new()
	toast_label.text = ""
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	toast_label.custom_minimum_size = Vector2(200, 50)
	toast_panel.add_child(toast_label)

	# Setup feedback timer
	feedback_timer = Timer.new()
	feedback_timer.wait_time = 1.0
	feedback_timer.one_shot = false
	feedback_timer.timeout.connect(_on_feedback_timer_timeout)
	add_child(feedback_timer)
	feedback_timer.start()

	# Connect to existing feedback capture nodes
	_connect_to_feedback_capture_nodes()

func _connect_to_feedback_capture_nodes() -> void:
	if not is_inside_tree():
		return
	var nodes = get_tree().get_nodes_in_group(FEEDBACK_CAPTURE_GROUP)
	for node in nodes:
		if node.has_signal("saved") and not node.is_connected("saved", _on_feedback_saved):
			node.connect("saved", _on_feedback_saved)

func _on_feedback_saved(_a = null, _b = null, _c = null) -> void:
	show_toast("Feedback saved")

func _on_feedback_timer_timeout() -> void:
	_connect_to_feedback_capture_nodes()

func show_toast(text: String, seconds: float = 2.0) -> void:
	if toast_label == null or toast_panel == null:
		return
	toast_label.text = text
	if _tween != null and _tween.is_valid():
		_tween.kill()
	toast_panel.position.y = -60.0
	toast_panel.modulate.a = 1.0

	# Slide down, hold, then fade out
	_tween = create_tween()
	_tween.tween_property(toast_panel, "position:y", 100.0, 0.5)
	_tween.tween_interval(seconds)
	_tween.tween_property(toast_panel, "modulate:a", 0.0, 1.0)
