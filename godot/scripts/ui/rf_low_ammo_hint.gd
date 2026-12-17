extends CanvasLayer
## The controller owns a small readout mounted on the gun's viewmodel.

const LOW_FRACTION := 0.25
const BLINK_HZ := 2.0
const ON_FRACTION := 0.5
const RETRY_SECONDS := 1.0
const AMBER := Color(0.69, 0.48, 0.22)
const MOUNT := Vector3(0.0, 0.074, -0.14)
const FONT_SIZE := 48
const PIXEL_SIZE := 0.00032
const OUTLINE_SIZE := 6

var _gun: Node
var _hint: Label3D
var _retry := 0.0
var _phase := 0.0


func _ready() -> void:
	_hint = Label3D.new()
	_hint.name = "LowAmmoHint"
	_hint.position = MOUNT
	_hint.font_size = FONT_SIZE
	_hint.pixel_size = PIXEL_SIZE
	_hint.outline_size = OUTLINE_SIZE
	_hint.modulate = AMBER
	_hint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hint.hide()
	add_child(_hint)


func _process(delta: float) -> void:
	if not is_instance_valid(_hint):
		return
	if not is_instance_valid(_gun) or not _gun.is_inside_tree():
		if _hint.get_parent() != self:
			_hint.get_parent().tree_exiting.disconnect(_detach)
			_detach()
		_clear_hint()
		_retry -= delta
		if _retry > 0.0:
			return
		_retry = RETRY_SECONDS
		if not _find_gun():
			return
		_retry = 0.0

	var ammo := int(_gun.get("ammo"))
	var capacity := int(_gun.get("mag_size"))
	if capacity <= 0 or ammo > capacity * LOW_FRACTION or _is_reloading():
		_clear_hint()
		return

	var message := "NO AMMO" if ammo <= 0 else "RELOAD"
	if _hint.text != message:
		_hint.text = message
		_phase = 0.0
	_hint.visible = _phase < ON_FRACTION
	_phase = fposmod(_phase + delta * BLINK_HZ, 1.0)


func _is_reloading() -> bool:
	if _gun.has_method("is_reloading"):
		return bool(_gun.call("is_reloading"))
	return "reloading" in _gun and bool(_gun.get("reloading"))


func _clear_hint() -> void:
	_hint.hide()
	_hint.text = ""


func _find_gun() -> bool:
	for candidate in get_tree().get_nodes_in_group("gun"):
		if _attach(candidate):
			return true
	var scene := get_tree().current_scene
	if scene == null:
		return false
	if _attach(scene):
		return true
	for candidate in scene.find_children("*", "Node", true, false):
		if candidate.get_script() != null and _attach(candidate):
			return true
	return false


func _attach(candidate: Node) -> bool:
	if not ("ammo" in candidate and "mag_size" in candidate):
		return false
	var mount := candidate as Node3D
	if "viewmodel" in candidate:
		mount = candidate.get("viewmodel") as Node3D
	if not is_instance_valid(mount) or not mount.is_inside_tree():
		return false
	_gun = candidate
	_hint.reparent(mount, false)
	mount.tree_exiting.connect(_detach, CONNECT_ONE_SHOT)
	return true


func _detach() -> void:
	_gun = null
	if is_inside_tree() and is_instance_valid(_hint):
		_clear_hint()
		_hint.reparent(self, false)


func _exit_tree() -> void:
	if is_instance_valid(_hint) and _hint.get_parent() != self:
		_hint.queue_free()
