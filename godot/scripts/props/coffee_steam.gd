extends Node3D
## CoffeeSteam follows the mug beneath the left dispenser in room_social.gd.

const MUG_SURFACE := Vector3(-0.21, 1.23, 0.31)
const WISP_COUNT := 8
const LIFETIME_SECONDS := 2.0
const RISE_METRES := 0.4
const DRIFT_METRES := 0.08
const SPREAD_DEGREES := 4.0
const WISP_SIZE := Vector2(0.16, 0.17)
const STEAM_COLOR := Color(0.79, 0.78, 0.75, 0.32)
const CURL_RATE := 2.2
const WISP_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform vec4 tint : source_color;
uniform float curl_rate;
varying float age;

void vertex() {
	age = INSTANCE_CUSTOM.y;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float phase = TIME * curl_rate + age * 6.28 - p.y * 1.25;
	p.x -= sin(phase) * (0.10 + 0.23 * age);
	p.x /= 0.32 + 0.35 * age;
	float softness = 1.0 - smoothstep(0.0, 1.0, length(p));
	float fade = smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.45, 1.0, age));
	ALBEDO = tint.rgb;
	ALPHA = tint.a * softness * fade;
}
"""

var _steam: GPUParticles3D


func _ready() -> void:
	add_to_group("coffee_steam")
	_steam = GPUParticles3D.new()
	_steam.name = "Wisps"
	_steam.emitting = false
	_steam.amount = WISP_COUNT
	_steam.lifetime = LIFETIME_SECONDS
	_steam.preprocess = LIFETIME_SECONDS
	_steam.local_coords = true
	_steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_steam.process_material = _motion()
	_steam.draw_pass_1 = _wisp()
	add_child(_steam)
	_bind_source.call_deferred()


func _bind_source() -> void:
	if not is_inside_tree():
		return
	var source := get_tree().get_first_node_in_group("coffee_steam_source") as Node3D
	if source != null:
		global_position = source.global_position
		_steam.emitting = true
		return
	var rooms := get_tree().get_first_node_in_group("hub_rooms")
	if rooms == null:
		return
	if not _place_at_counter(rooms) and rooms.has_signal("rooms_ready"):
		rooms.connect("rooms_ready", _on_rooms_ready.bind(rooms), CONNECT_ONE_SHOT)


func _on_rooms_ready(_count: int, rooms: Node) -> void:
	if is_inside_tree() and is_instance_valid(rooms):
		_place_at_counter(rooms)


func _place_at_counter(rooms: Node) -> bool:
	var counter := rooms.find_child("CoffeeCounter", true, false) as Node3D
	if counter == null:
		return false
	global_transform = counter.global_transform.translated_local(MUG_SURFACE)
	_steam.emitting = true
	return true


func _motion() -> ParticleProcessMaterial:
	var motion := ParticleProcessMaterial.new()
	var travel := Vector3(0.0, RISE_METRES, DRIFT_METRES)
	motion.direction = travel.normalized()
	motion.spread = SPREAD_DEGREES
	motion.gravity = Vector3.ZERO
	motion.initial_velocity_min = travel.length() / LIFETIME_SECONDS
	motion.initial_velocity_max = motion.initial_velocity_min
	return motion


func _wisp() -> QuadMesh:
	var shader := Shader.new()
	shader.code = WISP_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("tint", STEAM_COLOR)
	material.set_shader_parameter("curl_rate", CURL_RATE)
	var quad := QuadMesh.new()
	quad.size = WISP_SIZE
	quad.material = material
	return quad
