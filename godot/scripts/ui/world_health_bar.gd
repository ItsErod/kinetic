extends Node3D

@export var background_color: Color = Color(0.06, 0.07, 0.09, 0.85)
@export var foreground_color: Color = Color(1.0, 0.25, 0.2)
@export var border_color: Color = Color(0.25, 0.55, 1.0)

@onready var sprite_background: Sprite3D = Sprite3D.new()
@onready var sprite_foreground: Sprite3D = Sprite3D.new()

var hide_timer: Timer = Timer.new()
var last_damage_time: int = 0

func _ready() -> void:
	add_child(sprite_background)
	add_child(sprite_foreground)
	
	sprite_background.texture = create_texture(background_color)
	sprite_foreground.texture = create_texture(foreground_color)
	
	hide_timer.wait_time = 3.0
	hide_timer.one_shot = true
	hide_timer.timeout.connect(_on_hide_timeout)
	add_child(hide_timer)
	
	set_process(true)

func set_health(hp: float, max_hp: float) -> void:
	if hp <= 0:
		queue_free()
		return
	
	last_damage_time = Time.get_ticks_msec()
	var fraction: float = clamp(hp / max_hp, 0.0, 1.0)
	sprite_foreground.texture_rect.size.x = fraction * sprite_background.texture_rect.size.x

func set_team(team: String) -> void:
	if team == "team1":
		foreground_color = Color(1.0, 0.25, 0.2)
	elif team == "team2":
		foreground_color = Color(0.25, 0.55, 1.0)
	else:
		foreground_color = Color(1.0, 1.0, 1.0)
	
	sprite_foreground.texture = create_texture(foreground_color)

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		look_at(camera.global_transform.origin, Vector3.UP)

func _on_hide_timeout() -> void:
	if Time.get_ticks_msec() - last_damage_time >= 3000:
		queue_free()

func create_texture(color: Color) -> ImageTexture:
	var image := Image.new()
	image.create(64, 8, false, Image.FORMAT_RGBA8)
	image.fill(color)
	var texture := ImageTexture.new()
	texture.create_from_image(image)
	return texture
