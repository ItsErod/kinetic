extends Control

## Palette constants
const BG_COLOR = Color(0.02, 0.04, 0.07)
const PANEL_COLOR = Color(0.06, 0.08, 0.11, 0.9)
const TEXT_COLOR = Color(0.92, 0.94, 0.96)
const MUTED_COLOR = Color(0.55, 0.6, 0.66)
const RED_COLOR = Color(1.0, 0.25, 0.2)
const BLUE_COLOR = Color(0.25, 0.55, 1.0)
const CYAN_COLOR = Color(0.3, 0.9, 1.0)
const AMBER_COLOR = Color(1.0, 0.75, 0.2)

## Default values
var default_title = "COMING SOON"
var default_text = "This part of the tablet is not online yet."
var default_tag = "PLANNED"

## Variables
@export var page_title: String = ""
var rotation_angle: float = 0.0

## Signals
signal back_requested

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	set_process(true)
	page_title = default_title
	refresh()

func refresh() -> void:
	queue_redraw()

func handle_action(action: String) -> bool:
	if action == "accept" or action == "back":
		emit_signal("back_requested")
		return true
	return false

func on_shown(args: Dictionary) -> void:
	if args.has("title"):
		default_title = args["title"]
	if args.has("text"):
		default_text = args["text"]
	if args.has("tag"):
		default_tag = args["tag"]
	page_title = default_title
	refresh()

func self_test() -> bool:
	return true

func _process(delta: float) -> void:
	if DisplayServer.get_name() != "headless":
		rotation_angle += 20 * delta
		if rotation_angle >= 360:
			rotation_angle -= 360
		queue_redraw()

func _draw() -> void:
	var width = get_size().x
	var height = get_size().y
	var center_x = width / 2
	var center_y = height / 2

	draw_rect(Rect2(Vector2(), get_size()), BG_COLOR)

	## Title
	var title_font_size = 40
	var title_height = title_font_size + 10
	var title_width = _font().get_string_size(page_title, title_font_size).x
	var title_pos = Vector2(center_x - title_width / 2, center_y - title_height / 2)
	draw_string(_font(), title_pos, page_title, HORIZONTAL_ALIGNMENT_LEFT, title_width, title_font_size, TEXT_COLOR)

	## Tag chip
	var tag_font_size = 28
	var tag_height = tag_font_size + 10
	var tag_width = _font().get_string_size(default_tag, tag_font_size).x + 20
	var tag_pos = Vector2(center_x - tag_width / 2, center_y + title_height / 2 + 5)
	draw_rect(Rect2(tag_pos, Vector2(tag_width, tag_height)), PANEL_COLOR)
	draw_rect(Rect2(tag_pos, Vector2(tag_width, tag_height)), AMBER_COLOR, 2)
	draw_string(_font(), tag_pos + Vector2(10, (tag_height - tag_font_size) / 2), default_tag, HORIZONTAL_ALIGNMENT_LEFT, tag_width, tag_font_size, AMBER_COLOR)

	## Body paragraph
	var body_font_size = 22
	var max_body_width = 700
	var body_text = default_text
	var body_lines = body_text.split("\n")
	var line_height = body_font_size + 5
	var total_body_height = body_lines.size() * line_height
	var body_start_y = center_y + tag_height / 2 + total_body_height / 2 + 30
	for i in range(body_lines.size()):
		var line = body_lines[i]
		var line_width = _font().get_string_size(line, body_font_size).x
		if line_width > max_body_width:
			line_width = max_body_width
		var line_pos = Vector2(center_x - line_width / 2, body_start_y + i * line_height)
		draw_string(_font(), line_pos, line, HORIZONTAL_ALIGNMENT_LEFT, max_body_width, body_font_size, MUTED_COLOR)

	## Cyan ring
	if DisplayServer.get_name() != "headless":
		var ring_radius = 100
		var ring_thickness = 10
		var start_angle = deg_to_rad(rotation_angle)
		var end_angle = deg_to_rad(rotation_angle + 20)
		var ring_center = Vector2(center_x, center_y + total_body_height / 2 + 60)
		draw_arc(ring_center, ring_radius, start_angle, end_angle, ring_thickness, CYAN_COLOR)

	## BACK button
	var button_font_size = 22
	var button_text = "BACK"
	var button_width = _font().get_string_size(button_text, button_font_size).x + 40
	var button_height = button_font_size + 10
	var button_pos = Vector2(center_x - button_width / 2, height - button_height - 20)
	draw_rect(Rect2(button_pos, Vector2(button_width, button_height)), PANEL_COLOR)
	draw_string(_font(), button_pos + Vector2(20, (button_height - button_font_size) / 2), button_text, HORIZONTAL_ALIGNMENT_LEFT, button_width, button_font_size, TEXT_COLOR)

func _font() -> Font:
	return get_theme_default_font()
