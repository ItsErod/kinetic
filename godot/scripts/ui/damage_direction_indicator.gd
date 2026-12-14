## Child of a CanvasLayer; call flash(world_pos) to show a damage arc.
class_name DamageDirectionIndicator
extends Control

const WEDGE_LIFE: float = 0.6
const MAX_WEDGES: int = 6
const WEDGE_COLOR: Color = Color(1.0, 0.25, 0.2)
const WEDGE_RADIUS: float = 120.0
const WEDGE_THICKNESS: float = 14.0
const WEDGE_ARC: float = 0.5

var _wedges: Array[Dictionary] = []
var _active: int = 0
var _center: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center = size * 0.5
	for i in MAX_WEDGES:
		_wedges.append({
			"active": false,
			"angle": 0.0,
			"age": 0.0,
			"alpha": 0.0,
		})


func _process(delta: float) -> void:
	_center = size * 0.5
	var any_active := false
	for w in _wedges:
		if not w["active"]:
			continue
		any_active = true
		w["age"] = w["age"] + delta
		var t: float = clampf(w["age"] / WEDGE_LIFE, 0.0, 1.0)
		w["alpha"] = 1.0 - t
		if w["age"] >= WEDGE_LIFE:
			w["active"] = false
			w["alpha"] = 0.0
	if any_active:
		queue_redraw()


func _draw() -> void:
	for w in _wedges:
		if not w["active"]:
			continue
		var a: float = w["angle"]
		var alpha: float = w["alpha"]
		var col := WEDGE_COLOR
		col.a = alpha
		var half: float = WEDGE_ARC * 0.5
		var a0: float = a - half
		var a1: float = a + half
		var steps: int = 12
		var inner: float = WEDGE_RADIUS - WEDGE_THICKNESS * 0.5
		var outer: float = WEDGE_RADIUS + WEDGE_THICKNESS * 0.5
		var pts: PackedVector2Array = PackedVector2Array()
		for i in steps + 1:
			var ang: float = a0 + (a1 - a0) * (float(i) / float(steps))
			pts.append(_center + Vector2(cos(ang), sin(ang)) * outer)
		for i in range(steps, -1, -1):
			var ang: float = a0 + (a1 - a0) * (float(i) / float(steps))
			pts.append(_center + Vector2(cos(ang), sin(ang)) * inner)
		draw_colored_polygon(pts, col)


func flash(from_world_pos: Vector3) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var cam_pos: Vector3 = cam.global_position
	var to_hit: Vector3 = from_world_pos - cam_pos
	if to_hit.length_squared() < 0.0001:
		return
	var fwd: Vector3 = cam.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length_squared() < 0.0001:
		return
	fwd = fwd.normalized()
	var flat: Vector3 = Vector3(to_hit.x, 0.0, to_hit.z)
	if flat.length_squared() < 0.0001:
		return
	flat = flat.normalized()
	var dot: float = clampf(fwd.dot(flat), -1.0, 1.0)
	var angle: float = acos(dot)
	var cross: Vector3 = fwd.cross(flat)
	if cross.y > 0.0:
		angle = -angle
	var idx := _find_slot()
	if idx < 0:
		return
	_wedges[idx]["active"] = true
	_wedges[idx]["angle"] = angle
	_wedges[idx]["age"] = 0.0
	_wedges[idx]["alpha"] = 1.0
	queue_redraw()


func _find_slot() -> int:
	for i in MAX_WEDGES:
		if not _wedges[i]["active"]:
			return i
	var oldest: int = 0
	var max_age: float = -1.0
	for i in MAX_WEDGES:
		var age: float = _wedges[i]["age"]
		if age > max_age:
			max_age = age
			oldest = i
	return oldest
