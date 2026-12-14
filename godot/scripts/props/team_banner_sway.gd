extends Node3D
## Place the origin at the centre of the hanging rail. The cloth faces local +Z.

const RED := Color("#B02A2A")
const BLUE := Color("#2E6FD0")
const CLOTH_SIZE := Vector2(1.2, 3.0)
const WIDTH_CUTS := 6
const HEIGHT_CUTS := 10
const RAIL_SIZE := Vector3(1.36, 0.065, 0.075)
const RAIL_COLOR := Color("#514A40")
const RAIL_ROUGHNESS := 0.78
const SWAY_METRES := 0.095
const SWAY_RATE := 1.35
const FOLD_DEPTH := 0.035

const CLOTH_SHADER := """
shader_type spatial;
render_mode cull_disabled;

uniform vec4 team_color : source_color;
uniform float sway;
uniform float rate;
uniform float fold_depth;
uniform vec2 cloth_size;

const float FOLDS = 2.0 * TAU;
const float STRIPE_CENTER = 0.78;
const float STRIPE_HALF_WIDTH = 0.045;
const float CLOTH_ROUGHNESS = 0.94;

void vertex() {
	float u = UV.x;
	float v = UV.y;
	float phase = TIME * rate + MODEL_MATRIX[3].x;
	float wave = phase - 3.0 * v + u;
	float crease = FOLDS * u + 0.5 * sin(phase - v);
	// The rail pins the top row. The lower hem moves most.
	float billow = sway * sin(wave);
	float fold = fold_depth * sin(crease);
	VERTEX.z += v * (v * billow + fold);

	// Follow the changing slope so the folds catch the overcast light.
	float du = v * (v * sway * cos(wave) + FOLDS * fold_depth * cos(crease));
	float dv = 2.0 * v * billow + fold - 3.0 * v * v * sway * cos(wave)
		- 0.5 * v * fold_depth * cos(crease) * cos(phase - v);
	NORMAL = normalize(vec3(-du / cloth_size.x, dv / cloth_size.y, 1.0));
}

void fragment() {
	float edge = abs(UV.y - STRIPE_CENTER) - STRIPE_HALF_WIDTH;
	float aa = max(fwidth(UV.y), 0.0001);
	float stripe = 1.0 - smoothstep(-aa, aa, edge);
	ALBEDO = mix(team_color.rgb, vec3(1.0), stripe);
	ROUGHNESS = CLOTH_ROUGHNESS;
}
"""

var _team := "red"
var _fabric: ShaderMaterial


func _ready() -> void:
	add_to_group("team_banner")

	var rail_mesh := BoxMesh.new()
	rail_mesh.size = RAIL_SIZE
	var metal := StandardMaterial3D.new()
	metal.albedo_color = RAIL_COLOR
	metal.roughness = RAIL_ROUGHNESS
	rail_mesh.material = metal
	var rail := MeshInstance3D.new()
	rail.name = "Rail"
	rail.mesh = rail_mesh
	add_child(rail)

	var shader := Shader.new()
	shader.code = CLOTH_SHADER
	_fabric = ShaderMaterial.new()
	_fabric.shader = shader
	_fabric.set_shader_parameter("sway", SWAY_METRES)
	_fabric.set_shader_parameter("rate", SWAY_RATE)
	_fabric.set_shader_parameter("fold_depth", FOLD_DEPTH)
	_fabric.set_shader_parameter("cloth_size", CLOTH_SIZE)
	build(_team)

	var plane := PlaneMesh.new()
	plane.orientation = PlaneMesh.FACE_Z
	plane.size = CLOTH_SIZE
	plane.subdivide_width = WIDTH_CUTS
	plane.subdivide_depth = HEIGHT_CUTS
	plane.material = _fabric
	var cloth := MeshInstance3D.new()
	cloth.name = "Cloth"
	cloth.mesh = plane
	cloth.position.y = -CLOTH_SIZE.y * 0.5
	cloth.extra_cull_margin = SWAY_METRES + FOLD_DEPTH
	add_child(cloth)


## Safe before entering the tree and when changing teams in place.
func build(team: String) -> void:
	_team = team.strip_edges().to_lower()
	if _fabric != null:
		_fabric.set_shader_parameter("team_color", BLUE if _team == "blue" else RED)
