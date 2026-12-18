## Red Team Emblem UI widget. Inherits from Control. Exported var for emblem texture. Group 'team_emblems'.

extends Control
@export var emblem_texture: Texture2D

var sprite: Sprite2D

func _ready() -> void:
	sprite = Sprite2D.new()
	add_child(sprite)
	sprite.texture = emblem_texture
	self.add_to_group("team_emblems")

func set_emblem_texture(new_texture: Texture2D) -> void:
	emblem_texture = new_texture
	sprite.texture = emblem_texture
