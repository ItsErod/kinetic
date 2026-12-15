## A Node3D-based UI element for displaying health bars with team colors.
extends Node3D

## Stores the background color of the health bar.
@export var background_color: Color = Color(0.06, 0.07, 0.09, 0.85)
## Stores the foreground color of the health bar.
@export var foreground_color: Color = Color(1.0, 0.25, 0.2)
## Stores the border color of the health bar.
@export var border_color: Color = Color(0.25, 0.55, 1.0)

## Holds the sprite node for the background of the health bar.
@onready var sprite_background: Sprite3D = Sprite3D.new()
## Holds the sprite node for the foreground of the health bar.
@onready var sprite_foreground: Sprite3D = Sprite3D.new()

## Timer used to delay hiding the health bar after damage.
var hide_timer: Timer = Timer.new()
## Timestamp of the last time the health bar was damaged.
var last_damage_time: int = 0

## Initializes the health bar by adding sprites and setting up the timer.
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

## Updates the health bar's display based on current and maximum health.
func set_health(hp: float, max_hp: float) -> void:
	if hp <= 0:
		queue_free()
		return
	
	last_damage_time = Time.get_ticks_msec()
	var fraction: float = clamp(hp / max_hp, 0.0, 1.0)
	sprite_foreground.texture_rect.size.x = fraction * sprite_background.texture_rect.size.x

## Changes the team color of the health bar based on the team parameter.
func set_team(team: String) -> void:
	if team == "team1":
		foreground_color = Color(1.0, 0.25, 0.2)
	elif team == "team2":
		foreground_color = Color(0.25, 0.55, 1.0)
	else:
		foreground_color = Color(1.0, 1.0, 1.0)
	
	sprite_foreground.texture = create_texture(foreground_color)

## Processes each frame to orient the health bar towards the camera.
func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		look_at(camera.global_transform.origin, Vector3.UP)

## Handles the timeout event of the hide timer.
func _on_hide_timeout() -> void:
	if Time.get_ticks_msec() - last_damage_time >= 3000:
		queue_free()

## Creates an image texture filled with a specified color.
func create_texture(color: Color) -> ImageTexture:
	var image := Image.new()
	image.create(64, 8, false, Image.FORMAT_RGBA8)
	image.fill(color)
	var texture := ImageTexture.new()
	texture.create_from_image(image)
	return texture
