extends Node3D

@onready var area_lights = get_tree().get_nodes_in_group("area_lights")
@onready var light_shaft_mesh = CylinderMesh.new()
@onready var light_shaft_material = ShaderMaterial.new()

const VISIBILITY_RANGE_END = 40.0
const MAX_HEIGHT = 10.0
const ALPHA_VALUE = 0.06

var enabled = false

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
	
	var shader = Shader.new()
	shader.code = shader_code
	light_shaft_material.shader = shader
	
	if area_lights.size() > 0:
		for light in area_lights:
			add_light_shaft(light)
		
	get_tree().create_timer(2.0).timeout.connect(_on_timeout)

func _on_timeout():
	area_lights = get_tree().get_nodes_in_group("area_lights")
	for light in area_lights:
		add_light_shaft(light)

func add_light_shaft(light: Node) -> void:
	if not (light is SpotLight3D):
		return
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

func set_enabled(on: bool) -> void:
	enabled = on
	for child in get_children():
		child.visible = enabled
