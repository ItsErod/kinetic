## This script manages and renders light shafts for area lights in a 3D scene.
extends Node3D

## Holds all nodes tagged as "area_lights" from the scene tree.
@onready var area_lights = get_tree().get_nodes_in_group("area_lights")
## Cylinder mesh used to represent light shafts visually.
@onready var light_shaft_mesh = CylinderMesh.new()
## Shader material applied to the light shaft mesh for rendering effects.
@onready var light_shaft_material = ShaderMaterial.new()

## Defines the maximum visibility distance for light shafts.
const VISIBILITY_RANGE_END = 40.0
## Maximum height of the light shaft cylinder mesh.
const MAX_HEIGHT = 10.0
## Alpha value controlling transparency of the light shaft material.
const ALPHA_VALUE = 0.06

## Flag indicating whether light shaft rendering is enabled.
var enabled = false

## Initializes the light shaft mesh, shader, and material properties.
func _ready() -> void:
	light_shaft_mesh.top_radius = 0.1
	light_shaft_mesh.bottom_radius = 0.1
	light_shaft_mesh.height = MAX_HEIGHT
	
	var shader_code = """
shader_type spatial;
render_mode blend_additive, cull_back, depth_draw_never;

uniform vec4 light_color : hint_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float alpha_value = 0.06;

void fragment() {
	float fresnel = dot(normalize(view), normalize(NORMAL));
	float height_fade = smoothstep(0.9, 1.0, FRAGCOORD.z / VIEWPORT.z);
	ALBEDO = light_color.rgb;
	ALPHA = light_color.a * alpha_value * fresnel * height_fade;
}
"""
	
	## Shader object created from the GLSL code.
	var shader = Shader.new()
	shader.code = shader_code
	light_shaft_material.shader = shader
	
	if area_lights.size() > 0:
		for light in area_lights:
			add_light_shaft(light)
		
	get_tree().create_timer(2.0).timeout.connect(_on_timeout)

## Handles timeout event to refresh light shafts periodically.
func _on_timeout():
	area_lights = get_tree().get_nodes_in_group("area_lights")
	for light in area_lights:
		add_light_shaft(light)

## Creates a visual representation of a light shaft for a given spot light.
func add_light_shaft(light: SpotLight3D) -> void:
	if not light.has_method("get_range"):
		return
	
	var range = min(light.get_range(), MAX_HEIGHT)
	var angle = light.get_spot_angle()
	
	light_shaft_mesh.bottom_radius = tan(angle * 0.5) * range
	
	var cone_instance = MeshInstance3D.new()
	cone_instance.mesh = light_shaft_mesh
	cone_instance.material_override = light_shaft_material
	cone_instance.transform.origin = light.global_transform.origin + light.global_transform.basis.z * (range * 0.5)
	cone_instance.transform.basis = light.global_transform.basis
	
	add_child(cone_instance)

## Enables or disables the rendering of all light shafts.
func set_enabled(on: bool) -> void:
	enabled = on
	for child in get_children():
		child.visible = enabled
