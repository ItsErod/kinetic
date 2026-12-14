extends Control

@export var line_width: float = 2.0
@export var line_color: Color = Color(1.0, 0.25, 0.2) # Red accent
@export var fade_duration: float = 0.35
@export var scale_duration: float = 0.12
@export var initial_scale: float = 0.6
@export var final_scale: float = 1.2

var tween: Tween

func _ready():
	tween = create_tween()
	tween.set_loops(false)
	tween.set_speed_scale(1.0)

	mouse_filter = MOUSE_FILTER_IGNORE

func show_kill():
	if not is_visible_in_tree():
		return

	var center = get_viewport_rect().size / 2

	tween.interpolate_property(self, "modulate:a", 0.0, 1.0, fade_duration, Tween.TRANS_LINEAR, Tween.EASE_OUT)
	tween.interpolate_property(self, "scale", Vector2(initial_scale, initial_scale), Vector2(final_scale, final_scale), scale_duration, Tween.TRANS_QUAD, Tween.EASE_OUT)
	tween.start()

func _draw():
	draw_line(Vector2(-line_width / 2, -line_width / 2), Vector2(line_width / 2, line_width / 2), line_color, line_width)
	draw_line(Vector2(-line_width / 2, line_width / 2), Vector2(line_width / 2, -line_width / 2), line_color, line_width)
