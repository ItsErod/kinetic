extends Node3D
## FloorStencilLines paints local XZ rectangles. A custom build replaces the default hangar layout.

const HANGAR := Rect2(-4.0, 12.0, 8.0, 3.5)
const PAINT_Y := 0.01
const BAND_WIDTH := 0.48
const LINE_WIDTH := 0.16
const DASH_LENGTH := 0.95
const DASH_GAP := 0.55
const BAY_SIZE := 0.68
const BAY_SPACING := 2.0
const AMBER := Color("b18a51")
const CHARCOAL := Color("393733")
const YELLOW := Color("c3ab69")
const BAY_PAINT := Color("aca595")

const PAINT_SHADER := """
shader_type spatial;

uniform vec3 paint : source_color;
uniform vec3 charcoal : source_color;
uniform bool hazard = false;
uniform vec2 extent;
const float STRIPE_WIDTH = 0.32;
const float EDGE_WEAR = 0.028;
const float PATCH_SCALE = 5.0;
const float CHIP_SCALE = 86.0;

varying vec2 floor_pos;

void vertex() {
	floor_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float grain(vec2 cell) {
	vec3 p = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float wear_noise(vec2 pos) {
	vec2 cell = floor(pos);
	vec2 t = smoothstep(vec2(0.0), vec2(1.0), fract(pos));
	return mix(
		mix(grain(cell), grain(cell + vec2(1.0, 0.0)), t.x),
		mix(grain(cell + vec2(0.0, 1.0)), grain(cell + vec2(1.0)), t.x), t.y);
}

void fragment() {
	vec2 edge = min(UV, 1.0 - UV) * extent;
	float rim = 1.0 - smoothstep(0.0, EDGE_WEAR, min(edge.x, edge.y));
	float patches = wear_noise(floor_pos * PATCH_SCALE);
	float chips = wear_noise(floor_pos * CHIP_SCALE);
	float coverage = mix(chips, patches, 0.38) - rim * 0.28;
	vec3 pigment = paint;
	if (hazard) {
		vec2 metres = UV * extent;
		float stripe = mod(metres.x + metres.y, 2.0 * STRIPE_WIDTH);
		pigment = mix(charcoal, paint, step(STRIPE_WIDTH, stripe));
	}
	ALBEDO = pigment * mix(0.72, 1.0, patches);
	ROUGHNESS = mix(0.55, 0.78, chips);
	ALPHA = smoothstep(0.22, 0.37, coverage);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
"""

var _shader := Shader.new()
var _layout: Node3D


func _ready() -> void:
	add_to_group("floor_markings")
	if _layout == null:
		build(HANGAR, "all")


## Hazard follows the first long edge. Walkway and bay rows run parallel to it.
func build(rect: Rect2, style: String) -> void:
	rect = rect.abs()
	if not rect.is_finite() or not rect.has_area():
		return
	if style not in ["hazard", "walkway", "bay", "bays", "all"]:
		return
	if is_instance_valid(_layout):
		_layout.free()
	if _shader.code.is_empty():
		_shader.code = PAINT_SHADER
	_layout = Node3D.new()
	_layout.name = "FloorPaint"
	add_child(_layout)
	var center := rect.get_center()
	_layout.position = Vector3(center.x, PAINT_Y, center.y)
	var length := maxf(rect.size.x, rect.size.y)
	var width := minf(rect.size.x, rect.size.y)
	if rect.size.y > rect.size.x:
		_layout.rotation.y = PI * 0.5

	var row_width := width / 3.0 if style == "all" else width
	if style in ["hazard", "all"]:
		var band := minf(BAND_WIDTH, row_width)
		_quad("Hazard", Vector2(length, band), 0.0, (band - width) * 0.5, AMBER, true)
	if style in ["walkway", "all"]:
		var dash := minf(DASH_LENGTH, length)
		var pitch := dash + DASH_GAP
		var count := 1 + floori((length - dash) / pitch)
		var size := Vector2(dash, minf(LINE_WIDTH, row_width))
		for i in range(count):
			_quad("Dash%d" % i, size, (i - (count - 1) * 0.5) * pitch, 0.0, YELLOW)
	if style in ["bay", "bays", "all"]:
		var side := minf(BAY_SIZE, row_width)
		var count := maxi(1, floori(length / BAY_SPACING))
		var pitch := length / count
		var z := (width - side) * 0.5 if style == "all" else 0.0
		for i in range(count):
			_quad("Bay%02d" % (i + 1), Vector2(side, side), (i - (count - 1) * 0.5) * pitch, z, BAY_PAINT)


func _quad(label: String, size: Vector2, x: float, z: float, color: Color, hazard := false) -> void:
	var material := ShaderMaterial.new()
	material.shader = _shader
	material.set_shader_parameter("paint", color)
	material.set_shader_parameter("charcoal", CHARCOAL)
	material.set_shader_parameter("hazard", hazard)
	material.set_shader_parameter("extent", size)
	var quad := QuadMesh.new()
	quad.orientation = PlaneMesh.FACE_Y
	quad.size = size
	quad.material = material
	var mark := MeshInstance3D.new()
	mark.name = label
	mark.mesh = quad
	mark.position = Vector3(x, 0.0, z)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_layout.add_child(mark)
