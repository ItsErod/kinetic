extends Node3D

const SHAFT_COUNT := 6
const SKY_START := Vector3(-24.0, 9.0, 6.0)
const SKY_END := Vector3(24.0, 9.0, 22.0)
const SLOPE := Vector3(0.28, -1.0, 0.09)
const TOP_RADIUS := 0.85
const BASE_RADIUS := 2.6
const DAYLIGHT := Color(0.82, 0.87, 0.91, 0.085)
const MOTE_COUNT := 128
const MOTE_RADIUS := 0.013
const MOTE_ALPHA := 0.46
const DRIFT := Vector3(0.16, 0.29, 0.12)
const DRIFT_RATE := 0.47
const RATE_RANGE := Vector2(0.6, 1.4)
const DEPTH_RANGE := Vector2(0.06, 0.87)
const DUST_SEED := 997

const SHAFT_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;
uniform vec4 daylight : source_color;

void fragment() {
	// Fade grazing angles to soften the silhouette and dissolve near the floor.
	float chord = max(dot(NORMAL, VIEW), 0.0);
	float ends = smoothstep(0.0, 0.06, UV.y) * (1.0 - smoothstep(0.32, 1.0, UV.y));
	ALBEDO = daylight.rgb;
	ALPHA = daylight.a * chord * chord * ends;
}
"""

const MOTE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;
uniform vec4 daylight : source_color;
uniform vec3 drift;
uniform float rate;

void vertex() {
	float phase = INSTANCE_CUSTOM.x + TIME * rate * INSTANCE_CUSTOM.y;
	VERTEX += drift * sin(vec3(phase, phase * 0.73, phase * 1.31));
}

void fragment() {
	ALBEDO = daylight.rgb;
	ALPHA = daylight.a * max(dot(NORMAL, VIEW), 0.0);
}
"""


func _ready() -> void:
	# Allow other hub parts to finish registering their skylights.
	_build.call_deferred()


func _build() -> void:
	if not is_inside_tree():
		return
	var windows := get_tree().get_nodes_in_group(&"hub_clerestory")
	if windows.is_empty():
		return

	# Replace the nearest fallback slot for each known skylight.
	var slots: Array[Vector3] = []
	for i in range(SHAFT_COUNT):
		slots.append(SKY_START.lerp(SKY_END, float(i) / (SHAFT_COUNT - 1)))
	var anchors: Array[Vector3] = []
	for window in windows:
		if not window is Node3D:
			continue
		var point: Vector3 = window.global_position
		if point.y <= 0.0 or point in anchors:
			continue
		var nearest := slots[0]
		for slot in slots:
			if point.distance_squared_to(slot) < point.distance_squared_to(nearest):
				nearest = slot
		slots.erase(nearest)
		anchors.append(point)
		if slots.is_empty():
			break
	anchors.append_array(slots)

	var haze := _material(SHAFT_SHADER, DAYLIGHT)
	var dust := _material(MOTE_SHADER, Color(DAYLIGHT, MOTE_ALPHA))
	dust.set_shader_parameter(&"drift", DRIFT)
	dust.set_shader_parameter(&"rate", DRIFT_RATE)
	var speck := SphereMesh.new()
	speck.radius = MOTE_RADIUS
	speck.height = MOTE_RADIUS * 2.0
	speck.material = dust
	var rng := RandomNumberGenerator.new()
	rng.seed = DUST_SEED
	for anchor in anchors:
		_add_shaft(anchor, haze, speck, rng)


func _material(source: String, color: Color) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = source
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"daylight", color)
	return material


func _add_shaft(anchor: Vector3, haze: ShaderMaterial, speck: Mesh, rng: RandomNumberGenerator) -> void:
	var fall := SLOPE * anchor.y
	var cone := CylinderMesh.new()
	cone.cap_top = false
	cone.cap_bottom = false
	cone.top_radius = TOP_RADIUS
	cone.bottom_radius = BASE_RADIUS
	cone.height = fall.length()
	cone.material = haze

	var shaft := MeshInstance3D.new()
	shaft.mesh = cone
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shaft)
	var tilt := Basis(Quaternion(Vector3.DOWN, fall.normalized()))
	shaft.global_transform = Transform3D(tilt, anchor + fall * 0.5)

	# Sample disks along the cone, leaving room for each mote to drift.
	var cloud := MultiMesh.new()
	cloud.transform_format = MultiMesh.TRANSFORM_3D
	cloud.use_custom_data = true
	cloud.mesh = speck
	cloud.instance_count = MOTE_COUNT
	for i in range(MOTE_COUNT):
		var depth := rng.randf_range(DEPTH_RANGE.x, DEPTH_RANGE.y)
		var radius := lerpf(TOP_RADIUS, BASE_RADIUS, depth) - DRIFT.length()
		var disk := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * radius
		var pos := Vector3(disk.x, (0.5 - depth) * cone.height, disk.y)
		cloud.set_instance_transform(i, Transform3D(Basis.IDENTITY, pos))
		cloud.set_instance_custom_data(i, Color(rng.randf() * TAU, rng.randf_range(RATE_RANGE.x, RATE_RANGE.y), 0.0))

	var motes := MultiMeshInstance3D.new()
	motes.multimesh = cloud
	motes.extra_cull_margin = DRIFT.length()
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shaft.add_child(motes)
