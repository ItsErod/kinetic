## Child of the hub root; builds perimeter pipe bundles, cable trays, vents and corner pipes.
extends Node3D

const PIPE_HEIGHTS: Array[float] = [5.5, 6.2, 6.8]
const TRAY_HEIGHT: float = 4.8
const VENT_SPACING: float = 12.0
const FLANGE_SPACING: float = 4.0
const BRACKET_SPACING: float = 2.0
const VALVE_EVERY: int = 5
const PIPE_RADIUS_MIN: float = 0.08
const PIPE_RADIUS_MAX: float = 0.2
const PIPE_COUNT: int = 3
const PERIMETER: float = 120.0

var _rng: RandomNumberGenerator
var _metal_painted: StandardMaterial3D
var _metal_rusty: StandardMaterial3D
var _plastic_dark: StandardMaterial3D
var _cable_mat: StandardMaterial3D
var _flange_mat: StandardMaterial3D
var _bracket_mat: StandardMaterial3D
var _valve_mat: StandardMaterial3D
var _tray_mat: StandardMaterial3D
var _vent_mat: StandardMaterial3D
var _slat_mat: StandardMaterial3D
var _instance_count: int = 0

func _ready() -> void:
	_rng = RandomNumberGenerator.new()
	_rng.seed = 11
	_metal_painted = _make_mat(Color(0.55, 0.57, 0.6, 1.0), 0.85, 0.15)
	_metal_rusty = _make_mat(Color(0.45, 0.28, 0.18, 1.0), 0.9, 0.05)
	_plastic_dark = _make_mat(Color(0.12, 0.12, 0.13, 1.0), 0.3, 0.05)
	_cable_mat = _make_mat(Color(0.08, 0.08, 0.09, 1.0), 0.2, 0.02)
	_flange_mat = _make_mat(Color(0.4, 0.42, 0.45, 1.0), 0.9, 0.1)
	_bracket_mat = _make_mat(Color(0.3, 0.32, 0.35, 1.0), 0.85, 0.1)
	_valve_mat = _make_mat(Color(0.7, 0.2, 0.15, 1.0), 0.6, 0.2)
	_tray_mat = _make_mat(Color(0.35, 0.37, 0.4, 1.0), 0.85, 0.1)
	_vent_mat = _make_mat(Color(0.25, 0.26, 0.28, 1.0), 0.8, 0.1)
	_slat_mat = _make_mat(Color(0.15, 0.15, 0.16, 1.0), 0.7, 0.05)
	_build_pipes()
	_build_trays()
	_build_vents()
	_build_corner_pipes()


func _make_mat(base: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = base
	m.roughness = rough
	m.metallic = metal
	return m


func _add_mesh(mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3, scale: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.scale = scale
	add_child(mi)
	_instance_count += 1


func _build_pipes() -> void:
	var half: float = PERIMETER / 2.0
	var sides: Array[Vector3] = [
		Vector3(0, 0, -half),
		Vector3(0, 0, half),
		Vector3(-half, 0, 0),
		Vector3(half, 0, 0),
	]
	var side_rot: Array[Vector3] = [
		Vector3(0, 0, 0),
		Vector3(0, 0, 0),
		Vector3(0, 0, 0),
		Vector3(0, 0, 0),
	]
	for s in range(4):
		var wall_pos: Vector3 = sides[s]
		var is_horizontal: bool = s < 2
		for h in PIPE_HEIGHTS:
			var y: float = h
			for p in range(PIPE_COUNT):
				var radius: float = lerpf(PIPE_RADIUS_MIN, PIPE_RADIUS_MAX, _rng.randf())
				var offset: float = (p - 1) * 0.35
				var pipe_len: float = PERIMETER
				var cyl := CylinderMesh.new()
				cyl.top_radius = radius
				cyl.bottom_radius = radius
				cyl.height = pipe_len
				var mat: StandardMaterial3D = _metal_painted if _rng.randf() > 0.3 else _metal_rusty
				var pos: Vector3
				var rot: Vector3
				if is_horizontal:
					pos = wall_pos + Vector3(0, y + offset * 0.3, 0)
					rot = Vector3(0, 0, PI / 2)
				else:
					pos = wall_pos + Vector3(0, y + offset * 0.3, 0)
					rot = Vector3(PI / 2, 0, 0)
				_add_mesh(cyl, mat, pos, rot, Vector3.ONE)
				_add_flanges(wall_pos, y + offset * 0.3, is_horizontal, radius)
				_add_brackets(wall_pos, y + offset * 0.3, is_horizontal, radius)
				if p == 0 and _rng.randf() > 0.6:
					_add_valve(wall_pos, y, is_horizontal)


func _add_flanges(wall_pos: Vector3, y: float, is_horizontal: bool, radius: float) -> void:
	var flange_r: float = radius * 1.8
	var flange_h: float = 0.06
	var cyl := CylinderMesh.new()
	cyl.top_radius = flange_r
	cyl.bottom_radius = flange_r
	cyl.height = flange_h
	var count: int = int(PERIMETER / FLANGE_SPACING)
	for i in range(count):
		var dist: float = -PERIMETER / 2.0 + i * FLANGE_SPACING
		var pos: Vector3
		var rot: Vector3
		if is_horizontal:
			pos = wall_pos + Vector3(dist, y, 0)
			rot = Vector3(0, 0, PI / 2)
		else:
			pos = wall_pos + Vector3(0, y, dist)
			rot = Vector3(PI / 2, 0, 0)
		_add_mesh(cyl, _flange_mat, pos, rot, Vector3.ONE)


func _add_brackets(wall_pos: Vector3, y: float, is_horizontal: bool, radius: float) -> void:
	var box := BoxMesh.new()
	box.size = Vector3(radius * 2.5, 0.08, 0.12)
	var count: int = int(PERIMETER / BRACKET_SPACING)
	var mm := MultiMeshInstance3D.new()
	var multi := MultiMesh.new()
	multi.mesh = box
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.instance_count = count
	for i in range(count):
		var dist: float = -PERIMETER / 2.0 + i * BRACKET_SPACING
		var pos: Vector3
		var rot: Vector3
		if is_horizontal:
			pos = wall_pos + Vector3(dist, y - radius - 0.04, 0)
			rot = Vector3(0, 0, 0)
		else:
			pos = wall_pos + Vector3(0, y - radius - 0.04, dist)
			rot = Vector3(0, 0, 0)
		var xform := Transform3D(Basis(), pos)
		multi.set_instance_transform(i, xform)
	mm.multimesh = multi
	mm.material_override = _bracket_mat
	add_child(mm)
	_instance_count += 1


func _add_valve(wall_pos: Vector3, y: float, is_horizontal: bool) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.12
	torus.outer_radius = 0.18
	var pos: Vector3
	var rot: Vector3
	if is_horizontal:
		pos = wall_pos + Vector3(_rng.randf_range(-40, 40), y, 0.15)
		rot = Vector3(0, 0, 0)
	else:
		pos = wall_pos + Vector3(0, y, _rng.randf_range(-40, 40))
		rot = Vector3(0, 0, 0)
	_add_mesh(torus, _valve_mat, pos, rot, Vector3.ONE)


func _build_trays() -> void:
	var half: float = PERIMETER / 2.0
	var sides: Array[Vector3] = [
		Vector3(0, 0, -half),
		Vector3(0, 0, half),
		Vector3(-half, 0, 0),
		Vector3(half, 0, 0),
	]
	for s in range(4):
		var wall_pos: Vector3 = sides[s]
		var is_horizontal: bool = s < 2
		var tray_w: float = 0.5
		var tray_h: float = 0.15
		var tray_d: float = 0.04
		var bottom := BoxMesh.new()
		bottom.size = Vector3(tray_w, tray_d, PERIMETER)
		var left := BoxMesh.new()
		left.size = Vector3(tray_d, tray_h, PERIMETER)
		var right := BoxMesh.new()
		right.size = Vector3(tray_d, tray_h, PERIMETER)
		var pos_b: Vector3
		var pos_l: Vector3
		var pos_r: Vector3
		var rot: Vector3
		if is_horizontal:
			pos_b = wall_pos + Vector3(0, TRAY_HEIGHT, 0)
			pos_l = wall_pos + Vector3(0, TRAY_HEIGHT + tray_h / 2.0, -tray_w / 2.0)
			pos_r = wall_pos + Vector3(0, TRAY_HEIGHT + tray_h / 2.0, tray_w / 2.0)
			rot = Vector3(0, 0, 0)
		else:
			pos_b = wall_pos + Vector3(0, TRAY_HEIGHT, 0)
			pos_l = wall_pos + Vector3(-tray_w / 2.0, TRAY_HEIGHT + tray_h / 2.0, 0)
			pos_r = wall_pos + Vector3(tray_w / 2.0, TRAY_HEIGHT + tray_h / 2.0, 0)
			rot = Vector3(0, 0, 0)
		_add_mesh(bottom, _tray_mat, pos_b, rot, Vector3.ONE)
		_add_mesh(left, _tray_mat, pos_l, rot, Vector3.ONE)
		_add_mesh(right, _tray_mat, pos_r, rot, Vector3.ONE)
		_add_cables(wall_pos, TRAY_HEIGHT + tray_h * 0.3, is_horizontal)


func _add_cables(wall_pos: Vector3, y: float, is_horizontal: bool) -> void:
	var cable_r: float = 0.03
	var cyl := CylinderMesh.new()
	cyl.top_radius = cable_r
	cyl.bottom_radius = cable_r
	cyl.height = PERIMETER
	var count: int = 4
	var mm := MultiMeshInstance3D.new()
	var multi := MultiMesh.new()
	multi.mesh = cyl
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.instance_count = count
	for i in range(count):
		var offset: float = (i - 1.5) * 0.08
		var pos: Vector3
		var rot: Vector3
		if is_horizontal:
			pos = wall_pos + Vector3(0, y, offset)
			rot = Vector3(0, 0, PI / 2)
		else:
			pos = wall_pos + Vector3(offset, y, 0)
			rot = Vector3(PI / 2, 0, 0)
		var xform := Transform3D(Basis(), pos)
		multi.set_instance_transform(i, xform)
	mm.multimesh = multi
	mm.material_override = _cable_mat
	add_child(mm)
	_instance_count += 1


func _build_vents() -> void:
	var half: float = PERIMETER / 2.0
	var sides: Array[Vector3] = [
		Vector3(0, 0, -half),
		Vector3(0, 0, half),
		Vector3(-half, 0, 0),
		Vector3(half, 0, 0),
	]
	for s in range(4):
		var wall_pos: Vector3 = sides[s]
		var is_horizontal: bool = s < 2
		var count: int = int(PERIMETER / VENT_SPACING)
		for i in range(count):
			var dist: float = -PERIMETER / 2.0 + i * VENT_SPACING
			var pos: Vector3
			var rot: Vector3
			if is_horizontal:
				pos = wall_pos + Vector3(dist, 3.0, 0.05)
				rot = Vector3(0, 0, 0)
			else:
				pos = wall_pos + Vector3(0.05, 3.0, dist)
				rot = Vector3(0, 0, 0)
			_add_vent(pos, rot, is_horizontal)


func _add_vent(pos: Vector3, rot: Vector3, is_horizontal: bool) -> void:
	var frame := BoxMesh.new()
	frame.size = Vector3(1.2, 0.8, 0.05)
	_add_mesh(frame, _vent_mat, pos, rot, Vector3.ONE)
	for i in range(6):
		var slat := BoxMesh.new()
		slat.size = Vector3(1.1, 0.04, 0.06)
		var offset: float = -0.3 + i * 0.12
		var slat_pos: Vector3
		if is_horizontal:
			slat_pos = pos + Vector3(0, offset, 0.03)
		else:
			slat_pos = pos + Vector3(0.03, offset, 0)
		_add_mesh(slat, _slat_mat, slat_pos, rot, Vector3.ONE)


func _build_corner_pipes() -> void:
	var half: float = PERIMETER / 2.0
	var corners: Array[Vector3] = [
		Vector3(-half, 0, -half),
		Vector3(half, 0, -half),
		Vector3(-half, 0, half),
		Vector3(half, 0, half),
	]
	for c in corners:
		var radius: float = _rng.randf_range(PIPE_RADIUS_MIN, PIPE_RADIUS_MAX)
		var cyl := CylinderMesh.new()
		cyl.top_radius = radius
		cyl.bottom_radius = radius
		cyl.height = 8.0
		var mat: StandardMaterial3D = _metal_rusty if _rng.randf() > 0.5 else _metal_painted
		_add_mesh(cyl, mat, c + Vector3(0, 4.0, 0), Vector3.ZERO, Vector3.ONE)
		var flange := CylinderMesh.new()
		flange.top_radius = radius * 1.8
		flange.bottom_radius = radius * 1.8
		flange.height = 0.08
		_add_mesh(flange, _flange_mat, c + Vector3(0, 2.0, 0), Vector3.ZERO, Vector3.ONE)
		_add_mesh(flange, _flange_mat, c + Vector3(0, 6.0, 0), Vector3.ZERO, Vector3.ONE)
