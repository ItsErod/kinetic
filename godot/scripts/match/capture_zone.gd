## Child of a Node3D in the scene; adds itself to group "capture_zones".
class_name CaptureZone
extends Area3D

signal progress_changed(team: String, value: float)
signal captured(team: String)
signal contested(is_contested: bool)

@export var radius: float = 6.0
@export var capture_time: float = 10.0
@export var zone_name: String = "Zone"

var _progress: float = 0.0
var _team: String = ""
var _contested: bool = false
var _ring: MeshInstance3D
var _mat: StandardMaterial3D
var _shape: CylinderShape3D
var _col: CollisionShape3D
var _red_count: int = 0
var _blue_count: int = 0
var _last_team: String = ""

func _ready() -> void:
	add_to_group("capture_zones")
	_build()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_recount()
	_update_visual()

func _build() -> void:
	_shape = CylinderShape3D.new()
	_shape.radius = radius
	_shape.height = 2.0
	_col = CollisionShape3D.new()
	_col.shape = _shape
	add_child(_col)

	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = 0.1
	cyl.radial_segments = 32
	cyl.rings = 1
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.25)
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ring = MeshInstance3D.new()
	_ring.mesh = cyl
	_ring.material_override = _mat
	add_child(_ring)

func _process(_delta: float) -> void:
	_recount()
	var dt := 1.0 / Engine.get_frames_per_second()
	if _red_count > 0 and _blue_count > 0:
		_set_contested(true)
		_decay(dt)
	elif _red_count > 0:
		_set_contested(false)
		_capture("red", dt)
	elif _blue_count > 0:
		_set_contested(false)
		_capture("blue", dt)
	else:
		_set_contested(false)
		_decay(dt)
	_update_visual()

func _recount() -> void:
	_red_count = 0
	_blue_count = 0
	for b in get_overlapping_bodies():
		var t := _team_of(b)
		if t == "red":
			_red_count += 1
		elif t == "blue":
			_blue_count += 1

func _team_of(b: Node) -> String:
	if b.is_in_group("team_red"):
		return "red"
	if b.is_in_group("team_blue"):
		return "blue"
	if "team" in b:
		var t = b.team
		if t == "red" or t == "blue":
			return t
	return ""

func _capture(team: String, dt: float) -> void:
	if _team != team:
		_team = team
		_progress = 0.0
	_progress = minf(_progress + dt / capture_time, 1.0)
	progress_changed.emit(team, _progress)
	if _progress >= 1.0:
		captured.emit(team)

func _decay(dt: float) -> void:
	if _progress <= 0.0:
		return
	_progress = maxf(_progress - dt / capture_time, 0.0)
	progress_changed.emit(_team, _progress)

func _set_contested(v: bool) -> void:
	if v != _contested:
		_contested = v
		contested.emit(v)

func _update_visual() -> void:
	if _mat == null:
		return
	var c: Color
	if _contested:
		c = Color(1.0, 1.0, 1.0, 0.25)
	elif _team == "red":
		c = Color(1.0, 0.25, 0.2, 0.25 + 0.35 * _progress)
	elif _team == "blue":
		c = Color(0.25, 0.55, 1.0, 0.25 + 0.35 * _progress)
	else:
		c = Color(1.0, 1.0, 1.0, 0.25)
	_mat.albedo_color = c

func _on_body_entered(_b: Node) -> void:
	_recount()

func _on_body_exited(_b: Node) -> void:
	_recount()

func reset() -> void:
	_progress = 0.0
	_team = ""
	_contested = false
	_red_count = 0
	_blue_count = 0
	_recount()
	_update_visual()
	progress_changed.emit("", 0.0)
	contested.emit(false)
