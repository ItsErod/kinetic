## A control node that displays a crosshair with fading and scaling effects.
extends Control

## Width of the lines in the crosshair.
@export var line_width: float = 2.0
## Color of the lines in the crosshair.
@export var line_color: Color = Color(1.0, 0.25, 0.2) # Red accent
## Duration for the fade-in effect.
@export var fade_duration: float = 0.35
## Duration for the scaling effect.
@export var scale_duration: float = 0.12
## Initial scale factor for the crosshair.
@export var initial_scale: float = 0.6
## Final scale factor for the crosshair.
@export var final_scale: float = 1.2

## Tween object used to animate properties.
var tween: Tween

## Sets up the tween object when the node is ready.
func _ready():
	tween = create_tween()
	tween.set_loops(false)
	tween.set_speed_scale(1.0)

	mouse_filter = MOUSE_FILTER_IGNORE

## Triggers the display of the kill animation.
func show_kill():
	if not is_visible_in_tree():
		return

	var center = get_viewport_rect().size / 2

	tween.interpolate_property(self, "modulate:a", 0.0, 1.0, fade_duration, Tween.TRANS_LINEAR, Tween.EASE_OUT)
	tween.interpolate_property(self, "scale", Vector2(initial_scale, initial_scale), Vector2(final_scale, final_scale), scale_duration, Tween.TRANS_QUAD, Tween.EASE_OUT)
	tween.start()

## Draws the crosshair lines on the screen.
func _draw():
	draw_line(Vector2(-line_width / 2, -line_width / 2), Vector2(line_width / 2, line_width / 2), line_color, line_width)
	draw_line(Vector2(-line_width / 2, line_width / 2), Vector2(line_width / 2, -line_width / 2), line_color, line_width)
