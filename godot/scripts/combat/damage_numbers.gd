## Autoload or child of root; group damage_numbers.
class_name DamageNumbers
extends Node3D

signal spawned(amount: float, pos: Vector3, headshot: bool)

const POOL_SIZE := 24
const RISE_HEIGHT := 1.6
const DURATION := 0.8
const RED := Color(1.0, 0.25, 0.2)
const OFFWHITE := Color(0.92, 0.92, 0.9)

var _pool: Array[Label3D] = []
var _in_use: Array[Label3D] = []
var _scan_timer: Timer
var _ready_done := false

func _ready() -> void:
	add_to_group("damage_numbers")
	_build_pool()
	_scan_timer = Timer.new()
	_scan_timer.wait_time = 1.0
	_scan_timer.one_shot = false
	_scan_timer.timeout.connect(_scan_damageables)
	add_child(_scan_timer)
	_scan_timer.start()
	_ready_done = true

func _build_pool() -> void:
	for i in POOL_SIZE:
		var lbl := Label3D.new()
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.no_depth_test = true
		lbl.size = Vector2(1.0, 1.0)
		lbl.font_size = 28
		lbl.modulate = OFFWHITE
		lbl.visible = false
		lbl.position = Vector3.ZERO
		add_child(lbl)
		_pool.append(lbl)

func spawn_number(amount: float, world_pos: Vector3, headshot: bool = false) -> void:
	var lbl := _acquire()
	if lbl == null:
		return
	lbl.text = str(int(amount))
	if headshot:
		lbl.font_size = 44
		lbl.modulate = RED
	else:
		lbl.font_size = 28
		lbl.modulate = OFFWHITE
	lbl.position = world_pos
	lbl.visible = true
	lbl.modulate.a = 1.0
	_in_use.append(lbl)
	spawned.emit(amount, world_pos, headshot)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:z", world_pos.z + RISE_HEIGHT, DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.set_parallel(false)
	tw.tween_callback(_release.bind(lbl))

func _acquire() -> Label3D:
	for lbl in _pool:
		if not lbl.visible:
			return lbl
	return null

func _release(lbl: Label3D) -> void:
	lbl.visible = false
	if _in_use.has(lbl):
		_in_use.erase(lbl)

func _scan_damageables() -> void:
	var nodes := get_tree().get_nodes_in_group("damageable")
	for n in nodes:
		if n == null:
			continue
		if n.has_signal("damaged"):
			_connect_damageable(n)

func _connect_damageable(n: Node) -> void:
	if n.has_signal("damaged") and not n.is_connected("damaged", _on_damaged):
		n.connect("damaged", _on_damaged)

func _on_damaged(amount: float, pos: Vector3, headshot: bool = false) -> void:
	spawn_number(amount, pos, headshot)
