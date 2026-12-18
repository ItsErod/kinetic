extends CanvasLayer
## A receiver-mounted display. Only the controller lives on the canvas.

const DISPLAY_TIME := 1.2
const FADE_TIME := 0.3
const MOUNT := Vector3(-0.132, 0.04, 0.09)
const PANEL_SIZE := Vector2(0.2, 0.029)
const LINE_SIZE := Vector2(0.18, 0.0012)
const LINE_OFFSET := Vector3(0, -0.01, 0.0005)
const TEXT_OFFSET := Vector3(0, 0.002, 0.001)
const FONT_SIZE := 48
const PIXEL_SIZE := 0.00026
const NAME_LIMIT := 16
const INK := Color(0.92, 0.94, 0.96)
const RED := Color(0.93, 0.33, 0.32)
const GROUPS := [&"gun", &"range_bots", &"bot", &"match_state", &"tdm_match_flow", &"duet_event_bridge"]

var _panel: MeshInstance3D
var _line: MeshInstance3D
var _label: Label3D
var _fade: Tween


func _ready() -> void:
	layer = 60
	_panel = _quad(PANEL_SIZE, Color("181a1b"))
	_panel.position = MOUNT
	_panel.hide()
	add_child(_panel)
	_line = _quad(LINE_SIZE, RED)
	_line.position = LINE_OFFSET
	_panel.add_child(_line)
	_label = Label3D.new()
	_label.position = TEXT_OFFSET
	_label.font_size = FONT_SIZE
	_label.pixel_size = PIXEL_SIZE
	_label.outline_size = 0
	_label.modulate = INK
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_panel.add_child(_label)
	for group in GROUPS:
		for source in get_tree().get_nodes_in_group(group):
			_watch(source)
	# Some actors join their groups in _ready, after node_added.
	get_tree().node_added.connect(_watch, CONNECT_DEFERRED)


func _quad(size: Vector2, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = material
	var surface := MeshInstance3D.new()
	surface.mesh = quad
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return surface


func _watch(source: Node) -> void:
	if not is_instance_valid(source) or not is_inside_tree():
		return
	if source.is_in_group("gun"):
		_listen(source, &"shot_hit", _on_hit)
		if source.has_method("get_muzzle_marker"):
			var marker := source.call("get_muzzle_marker") as Node3D
			if is_instance_valid(marker) and marker.get_parent() is Node3D:
				var mount := marker.get_parent()
				if _panel.get_parent() == self:
					_panel.reparent(mount, false)
					mount.tree_exiting.connect(_detach, CONNECT_ONE_SHOT)
	if source.is_in_group("range_bots"):
		_listen(source, &"died", _on_range_death)
	elif source.is_in_group("bot"):
		_listen(source, &"died", _on_bot_death)
	if source.is_in_group("match_state") or source.is_in_group("tdm_match_flow") or source.is_in_group("duet_event_bridge"):
		for event in [&"kill", &"killed"]:
			_listen(source, event, _on_kill)


func _listen(source: Node, event: StringName, callback: Callable) -> void:
	if source.has_signal(event) and not source.is_connected(event, callback):
		source.connect(event, callback)


func _detach() -> void:
	if is_inside_tree() and is_instance_valid(_panel):
		_panel.hide()
		_panel.reparent(self, false)


func _exit_tree() -> void:
	if is_instance_valid(_panel) and _panel.get_parent() != self:
		_panel.queue_free()


func _on_range_death(bot: Node, headshot: bool) -> void:
	# Range bots attribute all deaths to the local shooter.
	_show_kill(bot, headshot)


func _on_bot_death(victim: Node, killer: Node) -> void:
	_on_kill(killer, victim)


func _on_hit(shooter: Node, target: Node, headshot: bool) -> void:
	# The gun reports hits after damage. Practice targets have no death signal.
	if not is_instance_valid(target) or not (target.is_in_group("target") or target.is_in_group("bot")):
		return
	var health = target.get("health")
	if (health is float or health is int) and health <= 0:
		_on_kill(shooter, target, headshot)


func _on_kill(killer: Variant, victim: Variant = null, headshot: bool = false) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player != null and killer == player and victim != player:
		_show_kill(victim, headshot)


func _show_kill(victim: Variant, headshot: bool) -> void:
	if not is_instance_valid(_panel) or _panel.get_parent() == self:
		return
	var title := "TARGET"
	if victim is Node and is_instance_valid(victim):
		var fallback := "TARGET" if victim.is_in_group("target") else str(victim.name)
		title = str(victim.get_meta("callsign", victim.get_meta("display_name", fallback)))
	elif victim is String or victim is StringName:
		title = str(victim)
	title = title.strip_edges().replace("\n", " ").left(NAME_LIMIT)
	_label.text = "ELIMINATED " + title + ("  HEADSHOT" if headshot else "")
	var font := ThemeDB.fallback_font
	_label.pixel_size = PIXEL_SIZE
	if font != null:
		var width := font.get_string_size(_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		_label.pixel_size = minf(PIXEL_SIZE, LINE_SIZE.x / maxf(width, 1.0))
	if _fade != null:
		_fade.kill()
	_set_fade(0.0)
	_panel.show()
	_fade = create_tween()
	_fade.tween_interval(DISPLAY_TIME - FADE_TIME)
	_fade.tween_method(_set_fade, 0.0, 1.0, FADE_TIME)
	_fade.tween_callback(_panel.hide)


func _set_fade(amount: float) -> void:
	_panel.transparency = amount
	_line.transparency = amount
	_label.modulate = Color(INK, 1.0 - amount)
