extends CanvasLayer
## KINETIC UI part: Speedometer.

@export var font_path = ""
@export var font_size = 48
@export var bar_height = 10
@export var bar_width = 300
@export var update_interval = 0.1

@onready var font := load(font_path) as Font
@onready var display_speed = 0.0
@onready var slide_text = ""
@onready var speed_label = Label.new()
@onready var speed_bar = TextureRect.new()

func _ready() -> void:
	group = "speedometer"
	set_layer(20)
	_setup_ui()
	call_deferred("_update_position")
	set_process(true)

func _setup_ui() -> void:
	speed_label.font = font
	speed_label.font_size = font_size
	speed_label.text = "0.0 m/s"
	add_child(speed_label)

	speed_bar.texture = ColorRect.new().texture
	speed_bar.rect_min_size = Vector2(bar_width, bar_height)
	add_child(speed_bar)

func _process(delta: float) -> void:
	display_speed = lerp(display_speed, get_player_speed(), delta / update_interval)
	_update_ui()

func _update_position() -> void:
	var screen_rect = get_viewport_rect()
	var position = Vector2(screen_rect.size.x / 2 - bar_width / 2, screen_rect.size.y - bar_height * 4)
	self.global_position = position

func _update_ui() -> void:
	var speed_str = str(round(display_speed * 10) / 10) + " m/s"
	if speed_str != speed_label.text:
		speed_label.text = speed_str

	var fill_ratio = clamp(display_speed / 16.0, 0.0, 1.0)
	var color = Color(0.85, 0.85, 0.85)
	if display_speed > 9.4:
		color = Color(0.25, 0.55, 1.0)
	if display_speed > 12.0:
		color = Color(1.0, 0.25, 0.2)
	speed_bar.texture.get_rect().size.x = bar_width * fill_ratio
	speed_bar.texture.get_rect().color = color

	var player := get_tree().get_first_node_in_group("player")
	if player == null or not player.has_method("horizontal_speed"):
		return

	if player.sliding:
		slide_text = "SLIDE"
	elif player.running:
		slide_text = "WALLRUN"
	else:
		for ability in player.abilities:
			if "sliding" in ability and ability.sliding:
				slide_text = "SLIDE"
				break
			elif "running" in ability and ability.running:
				slide_text = "WALLRUN"
				break
			else:
				slide_text = ""

func get_player_speed() -> float:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return 0.0

	if player.has_method("horizontal_speed"):
		return player.horizontal_speed()

	var velocity := player.velocity
	return sqrt(velocity.x * velocity.x + velocity.z * velocity.z)

func get_display_speed() -> float:
	return display_speed
