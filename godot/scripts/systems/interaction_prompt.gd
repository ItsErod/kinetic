## Wire as a child of the main scene (CanvasLayer). It finds the player and camera at runtime.
class_name InteractionPrompt
extends CanvasLayer

signal target_changed(node: Node)
signal interacted(node: Node)

@export var reach: float = 3.0

var _label: Label
var _panel: Panel
var _current: Node
var _camera: Camera3D
var _player: CharacterBody3D
var _space: PhysicsDirectSpaceState3D
var _last_target: Node

func _ready() -> void:
	layer = 10
	if not InputMap.has_action("interact"):
		InputMap.add_action("interact")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_E
		InputMap.action_add_event("interact", ev)
	_player = get_tree().get_first_node_in_group("player")
	if _player and _player is CharacterBody3D:
		_player = _player
	_space = get_tree().root.get_world_3d().direct_space_state
	_build_ui()
	_last_target = null
	_current = null

func _build_ui() -> void:
	_panel = Panel.new()
	_panel.name = "PromptPanel"
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.position = Vector2(-120, -110)
	_panel.size = Vector2(240, 60)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.07, 0.09, 0.85)
	style.border_color = Color(1.0, 0.25, 0.2, 0.6)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	_label = Label.new()
	_label.name = "PromptLabel"
	_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_color_override("font_color", Color(0.92, 0.92, 0.95))
	_label.add_theme_font_size_override("font_size", 18)
	_label.text = ""
	_panel.add_child(_label)
	_label.visible = false

func _physics_process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		if _player and not (_player is CharacterBody3D):
			_player = null
	if _player == null:
		_set_target(null)
		return
	_camera = _find_camera()
	if _camera == null:
		_set_target(null)
		return
	var origin: Vector3 = _camera.global_position
	var dir: Vector3 = _camera.global_transform.basis.z
	dir = -dir
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * reach)
	query.exclude = [_player]
	var hit: Dictionary = _space.intersect_ray(query)
	var target: Node = null
	if not hit.is_empty():
		var collider: Node = hit.get("collider")
		if collider != null:
			target = _resolve_interactable(collider)
	_set_target(target)

func _find_camera() -> Camera3D:
	var cam := get_tree().get_first_node_in_group("camera")
	if cam and cam is Camera3D:
		return cam
	var cams := get_tree().get_nodes_in_group("camera")
	for c in cams:
		if c is Camera3D:
			return c
	return null

func _resolve_interactable(node: Node) -> Node:
	if node.is_in_group("interactable") and node.has_method("interact"):
		return node
	if node.get_parent() != null:
		var p: Node = node.get_parent()
		if p.is_in_group("interactable") and p.has_method("interact"):
			return p
	return null

func _set_target(node: Node) -> void:
	if node == _last_target:
		return
	_last_target = node
	_current = node
	if node != null:
		var txt: String = "Press E"
		if "prompt_text" in node:
			var pt = node.get("prompt_text")
			if pt is String and pt != "":
				txt = pt
		_label.text = txt
		_label.visible = true
	else:
		_label.text = ""
		_label.visible = false
	target_changed.emit(node)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and _current != null:
		if _current.has_method("interact"):
			var arg: Node = _player
			_current.interact(arg)
		interacted.emit(_current)
		_set_target(null)
