## Autoload or child node: HUD crosshair tuning settings and visibility signal.

extends Node

signal crosshair_visibility_changed(visible: bool)

@export_group("HUD Crosshair Settings")
@export var crosshair_size: float = 12.0:
	set(value):
		crosshair_size = value
		_apply()
@export var crosshair_color: Color = Color(1.0, 1.0, 1.0, 1.0):
	set(value):
		crosshair_color = value
		_apply()
@export var crosshair_opacity: float = 1.0:
	set(value):
		crosshair_opacity = value
		_apply()

var _visible: bool = true:
	set(value):
		if value == _visible:
			return
		_visible = value
		_apply()
		crosshair_visibility_changed.emit(_visible)

var _hud: Node = null
var _crosshair: Node = null


func _ready() -> void:
	add_to_group("hud_crosshair_tuning")
	_find_hud()
	_apply()


func _process(_delta: float) -> void:
	if _hud == null:
		_find_hud()


func set_visible(value: bool) -> void:
	_visible = value


func is_visible() -> bool:
	return _visible


func _find_hud() -> void:
	_hud = get_tree().get_first_node_in_group("hud")
	if _hud == null:
		_hud = get_tree().get_first_node_in_group("ui")
	if _hud == null:
		return
	_crosshair = _find_child_named(_hud, "crosshair")
	if _crosshair == null:
		_crosshair = _find_child_named(_hud, "Crosshair")
	if _crosshair == null:
		_crosshair = _find_child_named(_hud, "reticle")
	if _crosshair == null:
		_crosshair = _find_child_named(_hud, "Reticle")


func _find_child_named(root: Node, name: String) -> Node:
	if root.name == name:
		return root
	for child in root.get_children():
		if child.name == name:
			return child
		var found := _find_child_named(child, name)
		if found != null:
			return found
	return null


func _apply() -> void:
	if _crosshair == null:
		return
	if "visible" in _crosshair:
		_crosshair.visible = _visible
	if "size" in _crosshair:
		_crosshair.size = crosshair_size
	if "scale" in _crosshair:
		_crosshair.scale = Vector2(crosshair_size, crosshair_size)
	if "color" in _crosshair:
		var c := crosshair_color
		c.a = crosshair_opacity
		_crosshair.color = c
	if "modulate" in _crosshair:
		var m := crosshair_color
		m.a = crosshair_opacity
		_crosshair.modulate = m
