extends CanvasLayer
## UI element to display a crosshair hit marker.

var control: Control = null
var tween: Tween = null


func _ready() -> void:
	control = Control.new()
	control.set_anchors_preset(Control.PRESET_FULL_RECT)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.visible = false
	control.draw.connect(_on_control_draw)
	add_child(control)
	add_to_group("hit_marker")

	# Scan for gun nodes and connect signals
	var guns = get_tree().get_nodes_in_group("gun")
	for gun in guns:
		if gun.has_signal("hit_confirmed"):
			gun.connect("hit_confirmed", _on_hit_confirmed)


func _on_control_draw() -> void:
	var center: Vector2 = control.size / 2.0
	var line_length := 10.0
	var line_width := 2.0

	# Draw two short diagonal lines crossing at screen center
	control.draw_line(Vector2(center.x - line_length, center.y - line_length), Vector2(center.x + line_length, center.y + line_length), Color(1.0, 1.0, 1.0), line_width)
	control.draw_line(Vector2(center.x - line_length, center.y + line_length), Vector2(center.x + line_length, center.y - line_length), Color(1.0, 1.0, 1.0), line_width)


func show_hit(kill: bool = false, headshot: bool = false) -> void:
	if control == null:
		return
	control.visible = true
	control.pivot_offset = control.size / 2.0
	control.modulate = Color(1.0, 0.25, 0.2) if kill else Color(1.0, 1.0, 1.0)
	control.queue_redraw()
	if tween != null and tween.is_valid():
		tween.kill()
	tween = create_tween()
	tween.tween_property(control, "scale", Vector2(2.0, 2.0), 0.09).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(control, "scale", Vector2(1.0, 1.0), 0.09).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_IN_OUT)
	# Fade the marker out after the pop
	tween.tween_property(control, "modulate:a", 0.0, 0.18)
	tween.tween_callback(_hide_marker)


func _hide_marker() -> void:
	if control != null:
		control.visible = false


func _on_hit_confirmed(kill: bool, headshot: bool) -> void:
	show_hit(kill, headshot)
