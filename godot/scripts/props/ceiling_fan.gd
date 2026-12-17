## Autoload this script as "CeilingFan" in the project settings.

extends Node3D

@export var team_color: Color = Color(1.0, 0.25, 0.2) # Default to red team color
@export var emissive_strength: float = 0.5

@onready var fan_mesh: MeshInstance3D = $Mesh
@onready var light_source: SpotLight3D = $SpotLight

func _ready() -> void:
	# Ensure input actions are registered
	if not InputMap.has_action("fan_toggle"):
		InputMap.add_action("fan_toggle")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_F5
		if not InputMap.action_has_event("fan_toggle", ev):
			InputMap.action_add_event("fan_toggle", ev)

	# Set up the fan mesh material
	if fan_mesh and fan_mesh.material_override:
		fan_mesh.material_override.emission_strength = emissive_strength
		fan_mesh.material_override.albedo_color = team_color

	# Set up the light source
	if light_source:
		light_source.color = team_color.lerp(Color.WHITE, 0.5)
		light_source.energy = 10.0
		light_source.range = 10.0

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_F5:
		toggle_fan()

func toggle_fan() -> void:
	if light_source:
		light_source.visible = !light_source.visible
