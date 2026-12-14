extends CanvasLayer
## UI element to display a crosshair hit marker.

@onready var control := Control.new()
@onready var tween := $Control.create_tween()

func _ready() -> void:
	add_child(control)
	control.group_add("hit_marker")
	
	# Scan for gun nodes and connect signals
	var guns = get_tree().get_nodes_in_group("gun")
	for gun in guns:
		if gun.has_method("connect") and "hit_confirmed" in gun.signals:
			gun.connect("hit_confirmed", self, "_on_hit_confirmed")

func _draw() -> void:
	var screen_size = get_viewport_rect().size
	var center = screen_size / 2
	var line_length = 10
	var line_width = 2
	
	# Draw four short diagonal lines around screen center
	draw_line(Vector2(center.x - line_length, center.y - line_length), Vector2(center.x + line_length, center.y + line_length), Color(1.0, 1.0, 1.0), line_width)
	draw_line(Vector2(center.x - line_length, center.y + line_length), Vector2(center.x + line_length, center.y - line_length), Color(1.0, 1.0, 1.0), line_width)

func show_hit(kill: bool = false, headshot: bool = false) -> void:
	control.visible = true
	tween.interpolate_property(control, "modulate", control.modulate, kill ? Color(1.0, 0.25, 0.2) : Color(1.0, 1.0, 1.0), 0.18)
	tween.interpolate_property(control, "scale", control.scale, Vector2(2.0, 2.0), 0.09, Tween.TRANS_QUINT, Tween.EASE_IN_OUT)
	tween.interpolate_property(control, "scale", control.scale, Vector2(1.0, 1.0), 0.09, Tween.TRANS_QUINT, Tween.EASE_IN_OUT)
	tween.start()
	
	# Schedule the marker to fade out after 0.18 seconds
	call_deferred("_hide_marker")

func _hide_marker() -> void:
	tween.interpolate_property(control, "modulate", control.modulate, Color(1.0, 1.0, 1.0, 0.0), 0.18)
	tween.start()

func _on_hit_confirmed(kill: bool, headshot: bool) -> void:
	show_hit(kill, headshot)
