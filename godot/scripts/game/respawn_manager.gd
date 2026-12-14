extends Node
## Manages respawning of game entities. Teleports them to random spawn points and provides spawn protection.

@export var spawn_protection_duration: float = 2.0

signal respawned(body: Node3D)

var _debug_label: Label

func _ready() -> void:
	add_to_group("respawn_manager")
	
	var canvas_layer := CanvasLayer.new()
	add_child(canvas_layer)
	
	_debug_label = Label.new()
	_debug_label.text = ""
	_debug_label.color = Color(1.0, 1.0, 1.0)
	_debug_label.rect_min_size = Vector2(100, 50)
	_debug_label.valign = Label.VAlign.CENTER
	_debug_label.halign = Label.HAlign.CENTER
	_debug_label.theme_override_font_color_selected = Color(1.0, 1.0, 1.0)
	_debug_label.theme_override_font_color_normal = Color(1.0, 1.0, 1.0)
	_debug_label.theme_override_font_color_focus = Color(1.0, 1.0, 1.0)
	_debug_label.theme_override_font_color_hover = Color(1.0, 1.0, 1.0)
	_debug_label.theme_override_font_color_pressed = Color(1.0, 1.0, 1.0)
	_debug_label.theme_override_font_color_disabled = Color(1.0, 1.0, 1.0)
	_debug_label.theme_override_font_color_icon = Color(1.0, 1.0, 1.0)
	_debug_label.theme_override_font_color_icon_selected = Color(1.0, 1.0, 1.0)
	_debug_label.theme_override_font_color_icon_focus = Color(1.0, 1.0, 1.0)
	_debug_label.theme_override_font_color_icon_hover = Color(1.0, 1.0, 1.0)
	_debug_label.theme_override_font_color_icon_pressed = Color(1.0, 1.0, 1.0)
	_debug_label.theme_override_font_color_icon_disabled = Color(1.0, 1.0, 1.0)
	_debug_label.rect_position = Vector2i(get_viewport_rect().size.x / 2 - _debug_label.rect_min_size.x / 2, get_viewport_rect().size.y / 2 - _debug_label.rect_min_size.y / 2)
	canvas_layer.add_child(_debug_label)

func respawn(body: Node3D, team: String = "red") -> void:
	var spawn_points := get_tree().get_nodes_in_group("player_spawn")
	if spawn_points.size() > 0:
		var random_spawn_point := spawn_points[randi() % spawn_points.size()]
		body.global_transform.origin = random_spawn_point.global_transform.origin
	else:
		body.global_transform.origin = Vector3.ZERO
	
	if body.has_method("velocity"):
		body.velocity = Vector3.ZERO
	
	body.set_meta("spawn_protected", true)
	call_deferred("_remove_spawn_protection", body)

	emit_signal("respawned", body)

func queue_respawn(body: Node3D, delay: float = 3.0, team: String = "red") -> void:
	_debug_label.text = str(delay).pad_zeros(2)
	_debug_label.visible = true
	call_deferred("_perform_queued_respawn", body, team)

func _perform_queued_respawn(body: Node3D, team: String) -> void:
	respawn(body, team)
	_debug_label.visible = false

func _remove_spawn_protection(body: Node3D) -> void:
	body.set_meta("spawn_protected", false)
