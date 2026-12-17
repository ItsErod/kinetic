## Autoload this script as HealthBar in the project settings.

extends Control

@onready var progress_rect := TextureProgressBar.new()
@onready var background := ColorRect.new()

func _ready() -> void:
	add_child(background)
	add_child(progress_rect)

	background.rect_min_size = Vector2(100, 20)
	background.color = Color(0.06, 0.07, 0.09, 0.85)
	
	progress_rect.rect_min_size = Vector2(100, 20)
	if ResourceLoader.exists("res://textures/health_bar.png"):
		progress_rect.texture_progress = ResourceLoader.load("res://textures/health_bar.png")
	else:
		print("Health bar texture not found.")
	progress_rect.value = 100
	progress_rect.rect_position = Vector2(0, 0)
	
	add_to_group("ui_elements")

func set_health(value: float) -> void:
	progress_rect.value = value
