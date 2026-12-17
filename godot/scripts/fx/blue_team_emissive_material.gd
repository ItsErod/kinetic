extends Node
## The group exposes the node that owns the shared shader material.

const BLUE := Color("#2a7bff")
const GLOW_STRENGTH := 0.35
const BLUE_GROUPS := [&"blue_team", &"team_blue"]
const GLOW_SHADER := """
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never;

uniform vec3 team_color : source_color;
uniform float glow_strength;

void fragment() {
	ALBEDO = vec3(0.0);
	EMISSION = team_color * glow_strength;
}
"""

var material: ShaderMaterial


func _ready() -> void:
	var shader := Shader.new()
	shader.code = GLOW_SHADER
	material = ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"team_color", BLUE)
	material.set_shader_parameter(&"glow_strength", GLOW_STRENGTH)
	add_to_group(&"blue_team_emissive")

	var tree := get_tree()
	tree.node_added.connect(_on_node_added)
	for group in BLUE_GROUPS:
		for prop in tree.get_nodes_in_group(group):
			_apply_glow(prop)


func _on_node_added(node: Node) -> void:
	if node is MeshInstance3D:
		# Let spawned props register their team in _ready first.
		_apply_glow.call_deferred(node)


func _apply_glow(node: Node) -> void:
	if not is_instance_valid(node) or not node is MeshInstance3D:
		return
	var prop := node as MeshInstance3D
	if not prop.is_inside_tree() or prop.material_overlay != null:
		return
	for group in BLUE_GROUPS:
		if prop.is_in_group(group):
			prop.material_overlay = material
			return
