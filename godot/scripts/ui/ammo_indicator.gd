## This script manages the UI for displaying ammo count in a game.
extends Control

## Holds the color of the ammo text.
@export var ammo_color: Color = Color(1.0, 0.25, 0.2)

## References the label node that displays the ammo count.
@onready var ammo_label: Label = $AmmoLabel

## Initializes the ammo label with specific styling and position.
func _ready() -> void:
	if ammo_label != null:
		ammo_label.add_theme_color_override("font_color", ammo_color)
		ammo_label.rect_min_size = Vector2(100, 50)
		ammo_label.text = "Ammo: 0"
		ammo_label.alignment = HORIZONTAL_ALIGNMENT_CENTER
		ammo_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	var tablet = get_tree().get_first_node_in_group("wrist_tablet")
	if tablet != null:
		add_to_group("ui_widgets")
		tablet.add_child(self)
	else:
		queue_free()

## Updates the displayed ammo count.
func update_ammo(count: int) -> void:
	if ammo_label != null:
		ammo_label.text = "Ammo: " + str(count)
