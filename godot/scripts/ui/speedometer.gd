extends CanvasLayer
## KINETIC UI part: Speedometer.

@export var font_path = ""
@export var font_size = 48
@export var bar_height = 10
@export var bar_width = 300
@export var update_interval = 0.1

var font: Font = null
var display_speed = 0.0
var slide_text = ""
var root_ctrl := Control.new()
var speed_label := Label.new()
var speed_bar := ColorRect.new()


func _ready() -> void:
	add_to_group("speedometer")
	layer = 20
	if font_path != "" and ResourceLoader.exists(font_path):
		font = load(font_path) as Font
	_setup_ui()
	call_deferred("_update_position")
	set_process(true)


func _setup_ui() -> void:
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_ctrl)
	if font != null:
		speed_label.add_theme_font_override("font", font)
	speed_label.add_theme_font_size_override("font_size", font_size)
	speed_label.text = "0.0 m/s"
	speed_label.position = Vector2(0, -font_size * 1.5)
	root_ctrl.add_child(speed_label)

	speed_bar.color = Color(0.85, 0.85, 0.85)
	speed_bar.size = Vector2(0, bar_height)
	speed_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(speed_bar)


func _process(delta: float) -> void:
	var t: float = clampf(delta / maxf(update_interval, 0.001), 0.0, 1.0)
	display_speed = lerpf(display_speed, get_player_speed(), t)
	_update_ui()


func _update_position() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var screen_rect := vp.get_visible_rect()
	root_ctrl.position = Vector2(screen_rect.size.x / 2 - bar_width / 2, screen_rect.size.y - bar_height * 4)


func _update_ui() -> void:
	var speed_str = str(round(display_speed * 10) / 10) + " m/s"

	var fill_ratio = clamp(display_speed / 16.0, 0.0, 1.0)
	var color = Color(0.85, 0.85, 0.85)
	if display_speed > 9.4:
		color = Color(0.25, 0.55, 1.0)
	if display_speed > 12.0:
		color = Color(1.0, 0.25, 0.2)
	speed_bar.size = Vector2(bar_width * fill_ratio, bar_height)
	speed_bar.color = color

	slide_text = ""
	var player = get_tree().get_first_node_in_group("player")
	if player != null and player.has_method("horizontal_speed"):
		if "sliding" in player and player.sliding:
			slide_text = "SLIDE"
		elif "running" in player and player.running:
			slide_text = "WALLRUN"
		elif "abilities" in player and player.abilities is Array:
			for ability in player.abilities:
				if ability == null:
					continue
				if "sliding" in ability and ability.sliding:
					slide_text = "SLIDE"
					break
				elif "running" in ability and ability.running:
					slide_text = "WALLRUN"
					break

	if slide_text != "":
		speed_str += "  " + slide_text
	if speed_str != speed_label.text:
		speed_label.text = speed_str


func get_player_speed() -> float:
	var player = get_tree().get_first_node_in_group("player")
	if player == null:
		return 0.0

	if player.has_method("horizontal_speed"):
		return float(player.horizontal_speed())

	if not ("velocity" in player):
		return 0.0
	var velocity: Vector3 = player.velocity
	return sqrt(velocity.x * velocity.x + velocity.z * velocity.z)


func get_display_speed() -> float:
	return display_speed
