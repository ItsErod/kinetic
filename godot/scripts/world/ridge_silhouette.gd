extends Node3D
## RidgeSilhouette surrounds the yard with four continuous, opaque horizons.
## Each layer has one draw surface and no physics or per-frame work.

const RADII := [380.0, 520.0, 700.0, 900.0]
const CREST_LIMITS := [110.0, 120.0, 130.0, 140.0]
const LOW_HEIGHT := 55.0
const MIN_ELEV_DEG := 9.0
const CLEARANCE := 0.1
const MIN_RELIEF := 6.0
const SKIRT_Y := -12.0
const TOOTH_MIN := 4.0
const TOOTH_MAX := 9.0
const TIP_LEFT := 0.31
const TIP_RIGHT := 0.69
# One bottom/top pair at each valley and tip, plus a closing pair.
const TEETH := [1056, 1152, 1248, 1344]
const TRIANGLE_LIMIT := 20000
const SEED_STRIDE := 7919
const NOISE_SCALE := 1.65
const NOISE_OCTAVES := 4
const NOISE_GAIN := 0.42
const NEAR_TINT := Color(0.34, 0.37, 0.38)
const FAR_TINT := Color(0.58, 0.61, 0.63)
const SKY_TINT := Color(0.61, 0.64, 0.66)
const GROUND_TINT := Color(0.50, 0.53, 0.56)
const NEAR_HAZE := 0.18
const FAR_HAZE := 0.60

const HAZE_SHADER := """
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;

uniform vec3 ridge_color : source_color;
uniform vec3 sky_color : source_color;
uniform vec3 ground_color : source_color;
uniform float crest_haze;

void fragment() {
	float height = UV.y;
	float mist = smoothstep(0.45, 1.0, height) * crest_haze;
	vec3 ridge = mix(ridge_color, sky_color, mist);
	ALBEDO = mix(ground_color, ridge, smoothstep(0.0, 1.0 / 3.0, height));
}
"""

@export var seed := 2049
@export_range(0, 4) var rings := 4
@export var auto_build := true

var _layers: Array[MeshInstance3D] = []
var _triangles := 0
var _min_elevation := 0.0


func _ready() -> void:
	add_to_group("ridge_silhouette")
	if auto_build:
		build()
	print("RIDGE rings=%d tris=%d min_elev_deg=%.3f" % [
		_layers.size(), _triangles, _min_elevation
	])


func clear() -> void:
	for layer in _layers:
		if is_instance_valid(layer):
			layer.free()
	_layers.clear()
	_triangles = 0
	_min_elevation = 0.0


func build() -> void:
	clear()
	if not is_in_group("ridge_silhouette"):
		add_to_group("ridge_silhouette")
	var count := clampi(rings, 0, RADII.size())
	if count == 0:
		return

	var shader := Shader.new()
	shader.code = HAZE_SHADER
	for index in range(count):
		var vertices := _strip_vertices(index)
		var mesh := _strip_mesh(vertices)
		mesh.surface_set_material(0, _haze_material(shader, index))

		var layer := MeshInstance3D.new()
		layer.name = "Ridge_%dm" % int(RADII[index])
		layer.set_meta("surface", "ridge_silhouette")
		layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		layer.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		layer.mesh = mesh
		add_child(layer)
		_layers.append(layer)

		_triangles += vertices.size() - 2
		var elevation := _lowest_angle(vertices)
		if index == 0 or elevation < _min_elevation:
			_min_elevation = elevation


func _haze_material(shader: Shader, index: int) -> ShaderMaterial:
	var depth := inverse_lerp(RADII.front(), RADII.back(), RADII[index])
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("ridge_color", NEAR_TINT.lerp(FAR_TINT, depth))
	material.set_shader_parameter("sky_color", SKY_TINT)
	material.set_shader_parameter("ground_color", GROUND_TINT)
	material.set_shader_parameter("crest_haze", lerpf(NEAR_HAZE, FAR_HAZE, depth))
	return material


func _ridge_profile(index: int) -> PackedFloat32Array:
	var radius: float = RADII[index]
	var count: int = TEETH[index]
	var noise := FastNoiseLite.new()
	noise.seed = seed + index * SEED_STRIDE
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = NOISE_SCALE
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = NOISE_OCTAVES
	noise.fractal_gain = NOISE_GAIN

	# Sample a circle in noise space so slopes also continue through north.
	var profile := PackedFloat32Array()
	profile.resize(count)
	var low := INF
	var high := -INF
	for i in range(count):
		var angle := TAU * i / count
		var sample_height := noise.get_noise_2d(sin(angle), cos(angle))
		profile[i] = sample_height
		low = minf(low, sample_height)
		high = maxf(high, sample_height)

	# At 900 m even 140 m falls below nine degrees. Lift the whole
	# profile there to preserve shallow undulations at the horizon.
	var floor_y := maxf(LOW_HEIGHT, radius * tan(deg_to_rad(MIN_ELEV_DEG)) + CLEARANCE)
	var ceiling_y := maxf(floor_y + MIN_RELIEF, CREST_LIMITS[index] - TOOTH_MAX)
	for i in range(count):
		var weight := inverse_lerp(low, high, profile[i]) if high > low else 0.0
		# Broader saddles let the next silhouette appear between peaks.
		profile[i] = lerpf(floor_y, ceiling_y, weight * weight)
	return profile


func _strip_vertices(index: int) -> PackedVector3Array:
	var radius: float = RADII[index]
	var profile := _ridge_profile(index)
	var count := profile.size()
	var step := TAU / count
	var rng := RandomNumberGenerator.new()
	rng.seed = seed + index * SEED_STRIDE
	var vertices := PackedVector3Array()
	vertices.resize(count * 4 + 2)
	for i in range(count):
		var angle := step * i
		var valley := profile[i]
		var next_valley := profile[(i + 1) % count]
		var offset := rng.randf_range(TIP_LEFT, TIP_RIGHT)
		var tip := lerpf(valley, next_valley, offset) + rng.randf_range(TOOTH_MIN, TOOTH_MAX)
		_write_pair(vertices, i * 4, radius, angle, valley)
		_write_pair(vertices, i * 4 + 2, radius, angle + step * offset, tip)

	# Copy both endpoints exactly, avoiding any roundoff at TAU.
	vertices[-2] = vertices[0]
	vertices[-1] = vertices[1]
	return vertices


func _write_pair(
		vertices: PackedVector3Array, start: int, radius: float, angle: float, height: float
) -> void:
	var x := radius * sin(angle)
	var z := -radius * cos(angle)
	vertices[start] = Vector3(x, SKIRT_Y, z)
	vertices[start + 1] = Vector3(x, height, z)


func _strip_mesh(vertices: PackedVector3Array) -> ArrayMesh:
	# Use a common height scale across each ring so the haze stays level
	# instead of following each tooth down the face of the ridge.
	var peak := 0.0
	for i in range(1, vertices.size(), 2):
		peak = maxf(peak, vertices[i].y)
	var uvs := PackedVector2Array()
	uvs.resize(vertices.size())
	for i in range(1, vertices.size(), 2):
		uvs[i] = Vector2(0.0, inverse_lerp(SKIRT_Y, peak, vertices[i].y))

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
	return mesh


static func _lowest_angle(vertices: PackedVector3Array) -> float:
	# The straight edge between two points above the elevation cone
	# stays above it, so testing each top vertex covers the entire strip.
	var min_slope := INF
	for i in range(1, vertices.size(), 2):
		var point := vertices[i]
		var distance := Vector2(point.x, point.z).length()
		if distance <= 0.0 or not point.is_finite():
			return -INF
		min_slope = minf(min_slope, point.y / distance)
	return rad_to_deg(atan(min_slope))


static func self_test() -> bool:
	var root := Node3D.new()
	var ridge = new()
	ridge.auto_build = false
	root.add_child(ridge)
	ridge.build()
	var ok := root.get_child_count() == 1 and ridge.get_child_count() == RADII.size()
	var triangles := 0
	for i in range(ridge.get_child_count()):
		var layer := ridge.get_child(i) as MeshInstance3D
		if layer == null or not layer.mesh is ArrayMesh or i >= RADII.size():
			ok = false
			break
		var mesh := layer.mesh as ArrayMesh
		if mesh.get_surface_count() != 1 or mesh.surface_get_primitive_type(0) != Mesh.PRIMITIVE_TRIANGLE_STRIP:
			ok = false
			break
		var vertices: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		if vertices.size() != TEETH[i] * 4 + 2:
			ok = false
			break
		triangles += vertices.size() - 2
		ok = ok and vertices[0] == vertices[-2] and vertices[1] == vertices[-1]
		ok = ok and _lowest_angle(vertices) >= MIN_ELEV_DEG
		for j in range(1, vertices.size(), 2):
			var point := vertices[j]
			if not is_equal_approx(Vector2(point.x, point.z).length(), RADII[i]):
				ok = false
				break
	ok = ok and triangles < TRIANGLE_LIMIT and triangles == ridge._triangles
	ridge.clear()
	ok = ok and ridge.get_child_count() == 0
	root.free()
	return ok
