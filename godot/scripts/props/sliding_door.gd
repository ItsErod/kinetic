## Child of a Node3D at the doorway; no external assets.
extends Node3D

@export var locked := false

var _panel_l: StaticBody3D
var _panel_r: StaticBody3D
var _trigger: Area3D
var _strip: MeshInstance3D
var _open := false
var _tween: Tween
var _close_t: Timer

const PANEL_W := 1.2
const PANEL_H := 2.4
const PANEL_D := 0.12
const OPEN_GAP := 2.4
const SLIDE := 0.35
const CLOSE_DELAY := 1.5

func _ready() -> void:
	_build()
	_set_strip(false)
	if locked:
		_close_panels()
	else:
		_open_panels()

func _build() -> void:
	_panel_l = _make_panel(-PANEL_W / 2.0)
	_panel_r = _make_panel(PANEL_W / 2.0)
	_trigger = _make_trigger()
	_strip = _make_strip()

func _make_panel(off_x: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "Panel"
	body.position = Vector3(off_x, PANEL_H / 2.0, 0.0)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(PANEL_W, PANEL_H, PANEL_D)
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.18, 0.19, 0.21)
	mat.metallic = 0.8
	mat.roughness = 0.4
	box.material = mat
	body.add_child(mesh)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(PANEL_W, PANEL_H, PANEL_D)
	col.shape = shape
	body.add_child(col)
	add_child(body)
	return body

func _make_trigger() -> Area3D:
	var area := Area3D.new()
	area.name = "Trigger"
	area.position = Vector3(0.0, PANEL_H / 2.0, 2.0)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(OPEN_GAP, PANEL_H, 4.0)
	col.shape = shape
	area.add_child(col)
	add_child(area)
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)
	return area

func _make_strip() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "StatusStrip"
	mi.position = Vector3(0.0, PANEL_H + 0.15, 0.0)
	var box := BoxMesh.new()
	box.size = Vector3(OPEN_GAP, 0.12, 0.12)
	mi.mesh = box
	var mat := StandardMaterial3D.new()
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.25, 0.2)
	mat.emission_energy_multiplier = 2.0
	mat.albedo_color = Color(0.1, 0.1, 0.1)
	box.material = mat
	add_child(mi)
	return mi

func _on_body_entered(body: Node3D) -> void:
	if locked:
		return
	if body.is_in_group("player"):
		_open_panels()

func _on_body_exited(body: Node3D) -> void:
	if locked:
		return
	if body.is_in_group("player"):
		_cancel_close()
		_close_t.start()

func _cancel_close() -> void:
	if _close_t and _close_t.is_stopped() == false:
		_close_t.stop()

func _open_panels() -> void:
	if _open:
		return
	_open = true
	_set_strip(true)
	_cancel_close()
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_panel_l, "position:x", -OPEN_GAP / 2.0, SLIDE)
	_tween.tween_property(_panel_r, "position:x", OPEN_GAP / 2.0, SLIDE)

func _close_panels() -> void:
	_open = false
	_set_strip(false)
	_cancel_close()
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_panel_l, "position:x", -PANEL_W / 2.0, SLIDE)
	_tween.tween_property(_panel_r, "position:x", PANEL_W / 2.0, SLIDE)

func _set_strip(open_state: bool) -> void:
	if _strip == null:
		return
	var mat: StandardMaterial3D = _strip.mesh.material
	if open_state:
		mat.emission = Color(0.34, 0.55, 0.28)
	else:
		mat.emission = Color(1.0, 0.25, 0.2)

func set_locked(on: bool) -> void:
	locked = on
	if on:
		_close_panels()
	else:
		_open_panels()

func _ready_timer() -> void:
	_close_t = Timer.new()
	_close_t.one_shot = true
	_close_t.wait_time = CLOSE_DELAY
	_close_t.timeout.connect(_do_close)
	add_child(_close_t)

func _do_close() -> void:
	if locked:
		return
	_close_panels()

func _init() -> void:
	_ready_timer()
