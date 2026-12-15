extends Node3D

@export var overcast_intensity: float = 0.5
@export var ambient_color: Color = Color(0.1, 0.1, 0.1)
@export var directional_color: Color = Color(0.3, 0.3, 0.3)

@onready var environment = get_tree().get_first_node_in_group("Environment")

func _ready() -> void:
	if environment == null:
		return
	
	# Adjust ambient light
	var ambient_shader = Shader.new()
	ambient_shader.code = """
shader_type spatial;
render_mode unshaded;

void fragment() {
	ALBEDO = COLOR;
}
"""
	
	var ambient_material = StandardMaterial3D.new()
	ambient_material.shader = ambient_shader
	ambient_material.albedo_color = ambient_color
	
	var ambient_light = DirectionalLight3D.new()
	ambient_light.name = "OvercastAmbientLight"
	ambient_light.direction = Vector3(-1, -1, -1).normalized()
	ambient_light.light_energy = overcast_intensity
	ambient_light.light_color = ambient_color
	ambient_light.create_specular_light = false
	ambient_light.material_override = ambient_material
	
	add_child(ambient_light)
	
	# Adjust directional light
	var directional_light = DirectionalLight3D.new()
	directional_light.name = "OvercastDirectionalLight"
	directional_light.direction = Vector3(1, -1, 1).normalized()
	directional_light.light_energy = overcast_intensity
	directional_light.light_color = directional_color
	directional_light.create_specular_light = true
	
	add_child(directional_light)
	
	# Apply to environment
	if environment.has_method("set_ambient_light"):
		environment.set_ambient_light(ambient_light)
	
	if environment.has_method("set_environment"):
		environment.set_environment(get_tree().get_current_scene().environment)
