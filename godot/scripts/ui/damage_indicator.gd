## Child of CanvasLayer (layer 25), group "damage_indicator".
extends CanvasLayer

const MAX_WEDGES := 8
const RADIUS := 220.0
const WEDGE_SIZE := Vector2(46.0, 26.0)
const FADE_TIME := 1.2

var _wedges: Array[Control] = []


func _ready() -> void:
	layer = 25
	add_to_group("damage_indicator")
	var player := get_tree().get_first_node_in_group("player")
	if player != null and player.has_signal("damage_taken"):
		player.damage_taken.connect(_on_damage_taken)


func _on_damage_taken(_amount: float, from_position: Vector3) -> void:
	if from_position == Vector3.ZERO:
		return
	show_hit(from_position)


func show_hit(from_world_pos: Vector3) -> void:
	if _wedges.size() >= MAX_WEDGES:
		_kill_oldest()
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var cam := get_tree().get_first_node_in_group("player_camera")
	if cam == null:
		return
	var fwd: Vector3 = cam.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length_squared() < 0.0001:
		return
	fwd = fwd.normalized()
	var to: Vector3 = from_world_pos - player.global_position
	to.y = 0.0
	if to.length_squared() < 0.0001:
		return
	to = to.normalized()
	var angle := atan2(to.y, to.x) - atan2(fwd.y, fwd.x)
	var center: Vector2 = get_viewport().get_visible_rect().size * 0.5
	var pos := center + Vector2(cos(angle), sin(angle)) * RADIUS
	_spawn_wedge(pos, angle)


func _spawn_wedge(pos: Vector2, angle: float) -> void:
	var w := Control.new()
	w.size = WEDGE_SIZE
	w.position = pos - WEDGE_SIZE * 0.5
	w.rotation = angle + PI / 2.0
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.modulate = Color(1.0, 1.0, 1.0, 0.85)
	add_child(w)
	_wedges.append(w)
	var tw := create_tween()
	tw.tween_property(w, "modulate:a", 0.0, FADE_TIME)
	tw.tween_callback(func() -> void:
		if is_instance_valid(w):
			w.queue_free()
		_wedges.erase(w))


func _kill_oldest() -> void:
	if _wedges.is_empty():
		return
	var w: Control = _wedges[0]
	_wedges.remove_at(0)
	if is_instance_valid(w):
		w.queue_free()
