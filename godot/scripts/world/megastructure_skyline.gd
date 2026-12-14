extends Node3D
class_name MegastructureSkyline

@export var auto_build := true
@export var seed := 2049
@export var count := 18
@export var ring_min := 260.0
@export var ring_max := 900.0
@export var height_min := 120.0
@export var height_max := 420.0
@export var center := Vector3.ZERO
# Gap centered on local +Z, measured between structure centers.
@export var keep_out_arc_deg := 0.0

var _structures: Array[Node3D] = []
var _mesh: BoxMesh
var _material: StandardMaterial3D


func _ready() -> void:
	add_to_group("megastructure_skyline")
	if auto_build:
		build()


func build() -> void:
	clear()
	add_to_group("megastructure_skyline")
	# Three boxes each: 55 structures * 36 triangles = 1980 maximum.
	var total := clampi(count, 0, 55)
	var gap := deg_to_rad(clampf(keep_out_arc_deg, 0.0, 360.0))
	if total == 0 or gap >= TAU:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var near_radius := maxf(0.0, minf(ring_min, ring_max))
	var far_radius := maxf(near_radius, maxf(ring_min, ring_max))
	var low := maxf(1.0, minf(height_min, height_max))
	var high := maxf(low, maxf(height_min, height_max))
	_material = StandardMaterial3D.new()
	_material.albedo_color = Color(0.42, 0.43, 0.43)
	_material.roughness = 0.95
	_material.metallic = 0.0
	_material.emission_enabled = false
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	_material.disable_fog = false
	_mesh = BoxMesh.new()
	_mesh.size = Vector3.ONE
	_mesh.material = _material
	for i in range(total):
		var angle := gap * 0.5 + (TAU - gap) * (i + rng.randf_range(0.2, 0.8)) / total
		var radius := rng.randf_range(near_radius, far_radius)
		var height := rng.randf_range(low, high)
		var width := rng.randf_range(40.0, 85.0)
		var depth := rng.randf_range(30.0, 65.0)
		var structure := Node3D.new()
		structure.name = "Megastructure_%02d" % i
		add_child(structure)
		_structures.append(structure)
		structure.position = center + Vector3(sin(angle) * radius, 0.0, cos(angle) * radius)
		structure.rotation.y = angle + rng.randf_range(-0.18, 0.18)
		_box(structure, Vector3(width * 1.5, height * 0.12, depth * 1.3), Vector3(0.0, height * 0.06, 0.0))
		_box(structure, Vector3(width, height * 0.73, depth), Vector3(0.0, height * 0.485, 0.0))
		var offset := width * rng.randf_range(-0.28, 0.28)
		_box(structure, Vector3(width * 0.85, height * 0.15, depth), Vector3(offset, height * 0.925, 0.0))


func clear() -> void:
	for structure in _structures:
		if is_instance_valid(structure):
			structure.free()
	_structures.clear()
	_mesh = null
	_material = null


func _box(parent: Node3D, size: Vector3, offset: Vector3) -> void:
	var block := MeshInstance3D.new()
	block.mesh = _mesh
	block.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	block.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	block.visibility_range_end = 1500.0
	parent.add_child(block)
	block.position = offset
	block.scale = size
