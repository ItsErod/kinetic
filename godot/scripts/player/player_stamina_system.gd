## Player stamina system. Attach as a child of the player CharacterBody3D.
extends Node3D

@export var max_stamina: float = 100.0
@export var consumption_rate: float = 20.0
@export var regeneration_rate: float = 10.0

var current_stamina: float = 100.0
var is_sprinting: bool = false

func _ready() -> void:
	add_to_group("player")
	current_stamina = max_stamina

func _process(delta: float) -> void:
	if is_sprinting:
		current_stamina -= consumption_rate * delta
		if current_stamina <= 0.0:
			current_stamina = 0.0
			is_sprinting = false
	else:
		current_stamina += regeneration_rate * delta
		if current_stamina > max_stamina:
			current_stamina = max_stamina

func can_sprint() -> bool:
	return current_stamina > 0.0

func start_sprint() -> void:
	if can_sprint():
		is_sprinting = true

func stop_sprint() -> void:
	is_sprinting = false

func get_stamina_ratio() -> float:
	if max_stamina <= 0.0:
		return 0.0
	return current_stamina / max_stamina
