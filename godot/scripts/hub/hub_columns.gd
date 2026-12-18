extends Node3D
## Child of the hub root; builds the column grid, plinths, trim, light strips, and I beams.

const POS_X := [-40.0, -20.0, 20.0, 40.0]
const POS_Z := [-40.0, -20.0, 20.0, 40.0]
const COL_W := 0.9
const COL_H := 8.0
const PLINTH_H := 0.3
const PLINTH_W := 0.2
const TRIM_Y := 1.0
const BEAM_Y := 7.5
const BEAM_W := 0.4
const BEAM_D := 0.6
const SPAWN := Vector3.ZERO
const SPAWN_CLEAR := 6.0
const LANE := 10.0
# Hub demo (Dec 14): no column inside a room footprint or in a room doorway (team locker door at x -40, armory at x 24..42, z -49..-31).
const SKIP_XZ := [Vector2(-40.0, -40.0), Vector2(40.0, -40.0)]

var _mat: Material
var _red: Material
var _blue: Material
var _steel: Material
var _concrete: Material
var _dark: Material

func _ready() -> void:
	add_to_group("hub_structure")
	_load_materials()
	_build()


func _load_materials() -> void:
	var path := "res://scripts/visual/material_lib.gd"
	if ResourceLoader.exists(path):
		var lib := load(path)
		if lib != null and lib.has_method("get_material"):
			_mat = lib.get_material("concrete")
			_red = lib.get_material("red")
			_blue = lib.get_material("blue")
			_steel = lib.get_material("steel")
		else:
			_fallback()
	else:
		_fallback()
	if _mat == null:
		_mat = _grey()
	if _red == null:
		_red = _emissive(Color(1.0, 0.25, 0.2))
	if _blue == null:
		_blue = _emissive(Color(0.25, 0.55, 1.0))
	if _steel == null:
		_steel = _grey(Color(0.35, 0.36, 0.38))
	_concrete = _grey(Color(0.42, 0.42, 0.44))
	_dark = _grey(Color(0.12, 0.12, 0.13))


func _fallback() -> void:
	_mat = _grey()
	_red = _emissive(Color(1.0, 0.25, 0.2))
	_blue = _emissive(Color(0.25, 0.55, 1.0))
	_steel = _grey(Color(0.35, 0.36, 0.38))


func _grey(col: Color = Color(0.5, 0.5, 0.52)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.9
	return m


func _emissive(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.05, 0.05, 0.05)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 2.0
	m.roughness = 0.4
	return m


func _build() -> void:
	var cols: Array[Vector3] = []
	for x in POS_X:
		for z in POS_Z:
			var pos := Vector3(x, 0.0, z)
			if pos.distance_to(SPAWN) < SPAWN_CLEAR:
				continue
			if absf(x) < LANE:
				continue
			if Vector2(x, z) in SKIP_XZ:
				continue
			cols.append(pos)
			_make_column(pos)
	_make_beams(cols)


func _make_column(pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	add_child(body)

	var col_mesh := BoxMesh.new()
	col_mesh.size = Vector3(COL_W, COL_H, COL_W)
	var col_mesh_node := MeshInstance3D.new()
	col_mesh_node.mesh = col_mesh
	col_mesh_node.position = Vector3(0.0, COL_H * 0.5, 0.0)
	col_mesh_node.material_override = _concrete
	body.add_child(col_mesh_node)

	var shape := BoxShape3D.new()
	shape.size = Vector3(COL_W, COL_H, COL_W)
	var col_col := CollisionShape3D.new()
	col_col.shape = shape
	col_col.position = Vector3(0.0, COL_H * 0.5, 0.0)
	body.add_child(col_col)

	var plinth_mesh := BoxMesh.new()
	plinth_mesh.size = Vector3(COL_W + PLINTH_W, PLINTH_H, COL_W + PLINTH_W)
	var plinth_node := MeshInstance3D.new()
	plinth_node.mesh = plinth_mesh
	plinth_node.position = Vector3(0.0, PLINTH_H * 0.5, 0.0)
	plinth_node.material_override = _dark
	body.add_child(plinth_node)

	var plinth_shape := BoxShape3D.new()
	plinth_shape.size = Vector3(COL_W + PLINTH_W, PLINTH_H, COL_W + PLINTH_W)
	var plinth_col := CollisionShape3D.new()
	plinth_col.shape = plinth_shape
	plinth_col.position = Vector3(0.0, PLINTH_H * 0.5, 0.0)
	body.add_child(plinth_col)

	var trim_mesh := BoxMesh.new()
	trim_mesh.size = Vector3(COL_W + 0.06, 0.12, COL_W + 0.06)
	var trim_node := MeshInstance3D.new()
	trim_node.mesh = trim_mesh
	trim_node.position = Vector3(0.0, TRIM_Y, 0.0)
	trim_node.material_override = _steel
	body.add_child(trim_node)

	var strip_mat := _red if pos.x < 0.0 else _blue
	var strip_mesh := BoxMesh.new()
	strip_mesh.size = Vector3(0.08, 0.5, 0.08)
	var strip_node := MeshInstance3D.new()
	strip_node.mesh = strip_mesh
	strip_node.material_override = strip_mat
	var side := -1.0 if pos.x < 0.0 else 1.0
	strip_node.position = Vector3(side * (COL_W * 0.5 + 0.02), TRIM_Y + 0.4, 0.0)
	body.add_child(strip_node)


func _make_beams(cols: Array[Vector3]) -> void:
	for i in range(cols.size()):
		for j in range(i + 1, cols.size()):
			var a: Vector3 = cols[i]
			var b: Vector3 = cols[j]
			if absf(a.x) < LANE or absf(b.x) < LANE:
				continue
			if absf(a.x - b.x) < 0.01 and absf(a.z - b.z) < 0.01:
				continue
			_make_beam(a, b)


func _make_beam(a: Vector3, b: Vector3) -> void:
	var mid := (a + b) * 0.5
	var len := a.distance_to(b)
	if len < 0.1:
		return
	var beam := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(BEAM_W, BEAM_D, len)
	beam.mesh = mesh
	beam.material_override = _steel
	beam.position = Vector3(mid.x, BEAM_Y, mid.z)
	beam.rotation.y = -atan2(b.z - a.z, b.x - a.x)
	add_child(beam)
