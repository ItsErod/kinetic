## Autoloaded script for displaying damage indicators above the player.

extends Node3D

@export var damage_amount: int = 0
@export var display_duration: float = 2.0

@onready var label := Label.new()
@onready var player: CharacterBody3D = get_tree().get_first_node_in_group("player")

func _ready():
	if player:
		add_child(label)
		label.rect_transform.rotation_degrees.y = 180
		label.font_size = 24
		label.color = Color(1.0, 0.25, 0.2)  # Red accent
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.visible = false

func show_damage(position: Vector3, damage: int):
	if not player:
		return
	
	label.text = str(damage)
	label.visible = true
	position.y += 1.0  # Offset above the player's head
	global_transform.origin = position
	
	call_deferred("_hide_damage", display_duration)

func _hide_damage():
	label.visible = false
