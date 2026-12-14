extends CanvasLayer
## The strip sits across the top of the first-person receiver.

const RED := Color(0.93, 0.33, 0.32)
const BLUE := Color(0.38, 0.62, 1.0)
const INK := Color(0.94, 0.93, 0.88)
const PLATE := Color(0.075, 0.071, 0.065, 0.88)
const MOUNT := Vector3(0.0, 0.064, 0.052)
const SIZE := Vector2(0.122, 0.028)
const SCORE_X := 0.043
const LINE_SIZE := Vector2(0.032, 0.001)
const LINE_Y := -0.011
const DEPTH := 0.0005
const FONT_SIZE := 48
const PIXEL_SIZE := 0.00032
const SECONDS_PER_MINUTE := 60

var _panel: MeshInstance3D
var _red: Label3D
var _clock: Label3D
var _blue: Label3D


func _ready() -> void:
	_panel = _surface(SIZE, PLATE)
	_panel.position = MOUNT
	_panel.hide()
	add_child(_panel)
	_red = _label(-SCORE_X, RED)
	_clock = _label(0.0, INK)
	_blue = _label(SCORE_X, BLUE)
	for score in [_red, _blue]:
		var line := _surface(LINE_SIZE, score.modulate)
		line.position = Vector3(score.position.x, LINE_Y, DEPTH)
		_panel.add_child(line)


func _surface(size: Vector2, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.render_priority = -1
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = material
	var surface := MeshInstance3D.new()
	surface.mesh = quad
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return surface


func _label(x: float, color: Color) -> Label3D:
	var label := Label3D.new()
	label.position = Vector3(x, 0.0, DEPTH)
	label.font_size = FONT_SIZE
	label.pixel_size = PIXEL_SIZE
	label.outline_size = 0
	label.modulate = color
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_panel.add_child(label)
	return label


func _process(_delta: float) -> void:
	if not is_instance_valid(_panel):
		return
	# The standalone match_state clock can advance even while TDM is idle.
	var flow := get_tree().get_first_node_in_group("tdm_match_flow")
	if flow == null:
		flow = get_tree().get_first_node_in_group("match_state")
	if flow == null or not _running(flow):
		_panel.hide()
		return
	var remaining = flow.get("time_left") if "time_left" in flow else flow.get("_time_left")
	if not (remaining is float or remaining is int) or remaining <= 0:
		_panel.hide()
		return
	var red := _score(flow, "red")
	var blue := _score(flow, "blue")
	if red < 0 or blue < 0:
		_panel.hide()
		return
	if _panel.get_parent() == self and not _mount():
		return
	var seconds := ceili(remaining)
	_red.text = str(red)
	_clock.text = "%02d:%02d" % [floori(float(seconds) / SECONDS_PER_MINUTE), seconds % SECONDS_PER_MINUTE]
	_blue.text = str(blue)
	_panel.show()


func _running(flow: Node) -> bool:
	for method in [&"is_running", &"is_live", &"is_active"]:
		if flow.has_method(method):
			return bool(flow.call(method))
	for flag in [&"running", &"active", &"is_running"]:
		if flag in flow:
			return bool(flow.get(flag))
	return "time_left" in flow


func _score(flow: Node, team: String) -> int:
	var value: Variant
	if flow.has_method("get_score"):
		value = flow.call("get_score", team)
	elif "scores" in flow and flow.get("scores") is Dictionary:
		value = flow.get("scores").get(team)
	elif (team + "_score") in flow:
		value = flow.get(team + "_score")
	return int(value) if value is int or value is float else -1


func _mount() -> bool:
	var gun := get_tree().get_first_node_in_group("gun")
	if gun == null or not "viewmodel" in gun:
		return false
	var mount := gun.get("viewmodel") as Node3D
	if not is_instance_valid(mount) or not mount.is_inside_tree():
		return false
	_panel.reparent(mount, false)
	mount.tree_exiting.connect(_detach, CONNECT_ONE_SHOT)
	return true


func _detach() -> void:
	if is_inside_tree() and is_instance_valid(_panel):
		_panel.hide()
		_panel.reparent(self, false)


func _exit_tree() -> void:
	if is_instance_valid(_panel) and _panel.get_parent() != self:
		_panel.queue_free()
