## Autoload this script as "TeamBanner" in the project settings.

extends Node2D

@export var team_color: Color = Color(1.0, 0.0, 0.0) # Default to red
@export var team_name: String = "Red Team"

@onready var banner_rect_node: Control = Control.new()
@onready var banner_texture: TextureRect = TextureRect.new()

func _ready() -> void:
	add_child(banner_rect_node)
	add_child(banner_texture)

	banner_rect_node.size = Vector2(200, 50)
	banner_texture.rect_min_size = banner_rect_node.size
	banner_texture.texture = create_team_texture()

func create_team_texture() -> Texture:
	var texture = ImageTexture.new()
	var image = Image.new()

	image.create(banner_rect_node.size.x, banner_rect_node.size.y, false, image.format)
	image.fill(team_color)

	texture.create_from_image(image)
	return texture

func _process(delta: float) -> void:
	banner_texture.rect_position = Vector2(10, 10) # Example position
