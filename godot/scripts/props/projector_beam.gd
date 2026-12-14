extends Node3D
## ProjectorBeam. Defaults match the briefing room in hub coordinates.

const LENS := Vector3(-47, 4.15, -16)
const SCREEN := Vector3(-57.6, 2.55, -16)
const SCREEN_SIZE := Vector2(6.0, 3.4)
const LENS_RADIUS := 0.08
const ASPECT := SCREEN_SIZE.y / SCREEN_SIZE.x
const MIN_THROW := 0.01
const VERTICAL_LIMIT := 0.999
const MOTE_COUNT := 20
const MOTE_RADIUS := 0.009
const MOTE_COLOR := Color(0.88, 0.81, 0.68, 0.65)
const DRIFT_RATE := 0.22
const DRIFT_SPAN := 0.12
const GOLDEN_ANGLE := 2.399963
const RADIAL_CENTER := 0.45
const RADIAL_VARIATION := 0.3
const RADIAL_FREQUENCY := 3.0
const VERTICAL_RATE := 0.7
const BEAM_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

const vec3 TINT = vec3(0.87, 0.78, 0.62);
const float OPACITY = 0.08;
const vec2 FLOW = vec2(0.055, 0.09);
varying vec3 shaft_pos;

void vertex() {
	shaft_pos = VERTEX;
}

float hash_cell(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float haze(vec2 p) {
	vec2 cell = floor(p);
	vec2 w = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(
		mix(hash_cell(cell), hash_cell(cell + vec2(1, 0)), w.x),
		mix(hash_cell(cell + vec2(0, 1)), hash_cell(cell + vec2(1)), w.x),
		w.y);
}

void fragment() {
	vec2 p = vec2(shaft_pos.y, shaft_pos.x + shaft_pos.z);
	float cloud = haze(p * 1.8 + FLOW * TIME);
	float grain = haze(p * 7.0 - FLOW.yx * TIME);
	float edge = smoothstep(0.0, 0.45, abs(dot(NORMAL, VIEW)));
	ALBEDO = TINT * (0.35 + 0.45 * cloud + 0.2 * grain) * edge;
	ALPHA = OPACITY;
}
"""

var _shaft: MeshInstance3D
var _cone: CylinderMesh
var _dust: MultiMeshInstance3D
var _motes: MultiMesh
var _target := SCREEN
var _aim_requested := false
var _phase := 0.0


func _ready() -> void:
	add_to_group("projector_beam")
	if not _aim_requested and position.is_zero_approx():
		position = LENS

	_cone = CylinderMesh.new()
	_cone.top_radius = LENS_RADIUS
	_cone.cap_top = false
	_cone.cap_bottom = false
	var shader := Shader.new()
	shader.code = BEAM_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	_shaft = MeshInstance3D.new()
	_shaft.mesh = _cone
	_shaft.material_override = material
	_shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shaft)

	var fleck := SphereMesh.new()
	fleck.radius = MOTE_RADIUS
	fleck.height = MOTE_RADIUS * 2.0
	var dust_material := StandardMaterial3D.new()
	dust_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dust_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dust_material.albedo_color = MOTE_COLOR
	fleck.material = dust_material
	_motes = MultiMesh.new()
	_motes.transform_format = MultiMesh.TRANSFORM_3D
	_motes.mesh = fleck
	_motes.instance_count = MOTE_COUNT
	_dust = MultiMeshInstance3D.new()
	_dust.multimesh = _motes
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dust)
	aim(_target)


## Aim from this node's lens origin at a world-space point.
func aim(target: Vector3) -> void:
	_target = target
	_aim_requested = true
	if not is_inside_tree() or not is_instance_valid(_shaft) or not is_instance_valid(_dust):
		return
	var offset := to_local(target)
	var distance := offset.length()
	var valid := offset.is_finite() and distance >= MIN_THROW
	_shaft.visible = valid
	_dust.visible = valid
	set_process(valid)
	if not valid:
		return
	var direction := offset / distance
	var up := Vector3.RIGHT if absf(direction.y) > VERTICAL_LIMIT else Vector3.UP
	# CylinderMesh runs from the lens at +Y to the screen at -Y.
	var frame := Basis.looking_at(direction, up) * Basis(Vector3.RIGHT, PI / 2.0)
	_cone.height = distance
	_cone.bottom_radius = distance * SCREEN_SIZE.x * 0.5 / LENS.distance_to(SCREEN)
	_shaft.transform = Transform3D(frame.scaled_local(Vector3(1, 1, ASPECT)), offset * 0.5)
	_dust.transform = Transform3D(frame, offset * 0.5)
	_update_motes()


func _process(delta: float) -> void:
	_phase += delta * DRIFT_RATE
	_update_motes()


func _update_motes() -> void:
	for i in MOTE_COUNT:
		_motes.set_instance_transform(i, Transform3D(Basis.IDENTITY, _mote_position(i)))


func _mote_position(i: int) -> Vector3:
	var depth := pow((i + 0.5) / MOTE_COUNT, 1.0 / 3.0)
	var radius := lerpf(LENS_RADIUS, _cone.bottom_radius, depth)
	var angle := i * GOLDEN_ANGLE
	var spread := RADIAL_CENTER + RADIAL_VARIATION * sin(angle * RADIAL_FREQUENCY)
	var point := Vector2.from_angle(angle) * spread
	point += Vector2(sin(_phase + angle), cos(_phase * VERTICAL_RATE - angle)) * DRIFT_SPAN
	return Vector3(point.x * radius, (0.5 - depth) * _cone.height, point.y * radius * ASPECT)
