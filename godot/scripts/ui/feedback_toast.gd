extends CanvasLayer
## Feedback Toast UI element for KINETIC.

@export var TOAST_LAYER := 130
@export var TOAST_GROUP := "toast"
@export var FEEDBACK_CAPTURE_GROUP := "feedback_capture"

@onready var toast_panel: PanelContainer = null
@onready var toast_label: Label = null
@onready var feedback_timer: Timer = null

func _ready() -> void:
	set_layer(TOAST_LAYER)
	add_to_group(TOAST_GROUP)

	# Create toast panel
	toast_panel = PanelContainer.new()
	toast_panel.size_flags_horizontal = SIZE_EXPAND_FILL
	toast_panel.size_flags_vertical = SIZE_SHRINK_CENTER
	toast_panel.rect_min_size = Vector2(200, 50)
	toast_panel.color = Color(0.06, 0.07, 0.09, 0.85)
	add_child(toast_panel)

	# Create toast label
	toast_label = Label.new()
	toast_label.text = ""
	toast_label.alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.add_color_override("font_color", Color(0.9, 0.9, 0.9))
	toast_label.rect_min_size = Vector2(200, 50)
	toast_panel.add_child(toast_label)

	# Create blue accent line
	var accent_line = LineEdit.new()
	accent_line.rect_min_size = Vector2(200, 2)
	accent_line.theme_override_font_color = Color(0.25, 0.55, 1.0)
	accent_line.rect_position = Vector2(0, 48)
	toast_panel.add_child(accent_line)

	# Setup feedback timer
	feedback_timer = Timer.new()
	feedback_timer.wait_time = 1.0
	feedback_timer.one_shot = false
	feedback_timer.connect("timeout", self, "_on_feedback_timer_timeout")
	add_child(feedback_timer)
	feedback_timer.start()

	# Connect to existing feedback capture nodes
	_connect_to_feedback_capture_nodes()

func _connect_to_feedback_capture_nodes() -> void:
	var nodes = get_tree().get_nodes_in_group(FEEDBACK_CAPTURE_GROUP)
	for node in nodes:
		if node.has_method("connect") and "saved" in node.signals:
			node.saved.connect(show_toast.bind("Feedback saved"))

func _on_feedback_timer_timeout() -> void:
	_connect_to_feedback_capture_nodes()

func show_toast(text: String, seconds: float = 2.0) -> void:
	toast_label.text = text

	# Slide down animation
	create_tween().tween_property(toast_panel, "rect_position:y", 100, 0.5).start()

	# Fade out animation
	call_deferred("_fade_out_toast", seconds + 0.5)

func _fade_out_toast(seconds: float) -> void:
	create_tween().tween_property(toast_panel, "modulate:a", 0, 1.0).call_deferred("_reset_toast").start()
