extends Node3D

## Class to manage visual effects presets.
## Exported vars for effect names and settings.
## Signals for preset change.
## Groups: ShaderMaterial.

@export var effect_name: String = "Default"
## Controls the intensity level of the visual effect.
@export var intensity: float = 1.0
## Stores the color tint applied to the visual effect.
@export var color_tint: Color = Color(1.0, 1.0, 1.0)

## Emitted when a visual effect preset is changed.
signal preset_changed(effect_name: String, intensity: float, color_tint: Color)

## Initializes the node by connecting signals to relevant methods.
func _ready() -> void:
	# Connect signals if needed
	var shader_materials = get_tree().get_nodes_in_group("ShaderMaterial")
	for mat in shader_materials:
		if mat.has_method("_on_preset_changed"):
			preset_changed.connect(mat._on_preset_changed.bind())

## Applies the current preset settings to all ShaderMaterials in the group.
func apply_preset() -> void:
	# Apply the current preset to all ShaderMaterials in the group
	var shader_materials = get_tree().get_nodes_in_group("ShaderMaterial")
	for mat in shader_materials:
		if mat.has_method("set_shader_parameter"):
			mat.set_shader_parameter("effect_name", effect_name)
			mat.set_shader_parameter("intensity", intensity)
			mat.set_shader_parameter("color_tint", color_tint)

## Updates the preset settings with new values and emits the "preset_changed" signal.
func _on_preset_changed(new_effect_name: String, new_intensity: float, new_color_tint: Color) -> void:
	effect_name = new_effect_name
	intensity = new_intensity
	color_tint = new_color_tint
	emit_signal("preset_changed", effect_name, intensity, color_tint)
