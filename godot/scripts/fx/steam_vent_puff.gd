extends Node3D
## SteamVentPuff. Each vent owns its emitter and independent burst timer.

const VENT_GROUPS := [&"vent_fan", &"vent"]
const EMITTER_NAME := &"SteamVentPuff"
const SCAN_SECONDS := 2.0
const BURST_SECONDS := 3.0
const INTERVAL_MIN := 8.0
const INTERVAL_MAX := 15.0
const PARTICLE_COUNT := 48
const PUFF_SIZE := Vector2(0.55, 0.55)
const SOURCE_RADIUS := 0.075
const DRIFT_MIN := 0.16
const DRIFT_MAX := 0.35
const SPREAD_DEGREES := 32.0
const LIFT := Vector3(0.0, 0.27, 0.0)
const BOUNDS := AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))

const STEAM_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

const float GREY = 0.65;
const float OPACITY = 0.105;
const float FADE_IN = 0.12;
const float FADE_OUT = 0.28;
const float START_SCALE = 0.32;
const float END_SCALE = 1.55;
varying float density;

void vertex() {
	float age = INSTANCE_CUSTOM.y;
	density = smoothstep(0.0, FADE_IN, age) * (1.0 - smoothstep(FADE_OUT, 1.0, age));
	VERTEX.xy *= mix(START_SCALE, END_SCALE, age);
	MODELVIEW_MATRIX = mat4(vec4(1.0, 0.0, 0.0, 0.0),
		vec4(0.0, 1.0, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), MODELVIEW_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = max(0.0, 1.0 - dot(p, p));
	ALBEDO = vec3(GREY);
	ALPHA = OPACITY * density * edge * edge;
}
"""

var _quad: QuadMesh
var _motion: ParticleProcessMaterial


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var scan := Timer.new()
	scan.wait_time = SCAN_SECONDS
	scan.timeout.connect(_find_vents)
	add_child(scan)
	scan.start()
	_find_vents.call_deferred()


func _find_vents() -> void:
	if not is_inside_tree():
		return
	for group in VENT_GROUPS:
		for node in get_tree().get_nodes_in_group(group):
			var vent := node as Node3D
			if not is_instance_valid(vent) or vent.is_queued_for_deletion():
				continue
			if vent.get_node_or_null(NodePath(EMITTER_NAME)) == null:
				_attach(vent)


func _build_resources() -> void:
	var shader := Shader.new()
	shader.code = STEAM_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	_quad = QuadMesh.new()
	_quad.size = PUFF_SIZE
	_quad.material = material

	_motion = ParticleProcessMaterial.new()
	_motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	_motion.emission_sphere_radius = SOURCE_RADIUS
	_motion.direction = Vector3.FORWARD
	_motion.spread = SPREAD_DEGREES
	_motion.initial_velocity_min = DRIFT_MIN
	_motion.initial_velocity_max = DRIFT_MAX
	_motion.gravity = LIFT


func _attach(vent: Node3D) -> void:
	if _quad == null:
		_build_resources()
	var puff := GPUParticles3D.new()
	puff.name = EMITTER_NAME
	puff.emitting = false
	puff.amount = PARTICLE_COUNT
	# One cycle distributes emission across the burst, then the last wisps fade.
	puff.one_shot = true
	puff.lifetime = BURST_SECONDS
	puff.local_coords = false
	puff.visibility_aabb = BOUNDS
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puff.process_material = _motion
	puff.draw_pass_1 = _quad
	vent.add_child(puff)

	var timer := Timer.new()
	timer.one_shot = true
	puff.add_child(timer)
	timer.timeout.connect(_burst.bind(puff, timer))
	timer.start(randf_range(INTERVAL_MIN, INTERVAL_MAX))


func _burst(puff: GPUParticles3D, timer: Timer) -> void:
	if not is_instance_valid(puff) or not is_instance_valid(timer):
		return
	puff.restart()
	timer.start(randf_range(INTERVAL_MIN, INTERVAL_MAX))
