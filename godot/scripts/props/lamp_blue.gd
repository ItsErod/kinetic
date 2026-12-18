extends StaticBody3D

## Wall lamp facing west. A single unpositioned hub part serves both entrances.
const LOCKER_MOUNT := Vector3(-40.2, 1.6, -38.3)
const BRIEFING_MOUNT := Vector3(-40.2, 1.6, -18.7)
const TEAM_BLUE := Color(0.18, 0.44, 0.82)
const STEEL := Color("#222d38")
const GLOW := Color("#70caff")
const PLATE := Vector3(0.06, 0.64, 0.3)
const FRAME := Vector3(0.08, 0.54, 0.24)
const LENS := Vector3(0.04, 0.4, 0.16)
const DEPTH := PLATE.x + FRAME.x + LENS.x
const LIGHT_OFFSET := 0.15
const LIGHT_RANGE := 3.5
const LIGHT_ENERGY := 1.2

var prompt_text := "Press E to toggle blue lamp"
var _light: OmniLight3D
var _lens: StandardMaterial3D


func _ready() -> void:
	if position == Vector3.ZERO:
		var hub := get_tree().get_first_node_in_group("hub_rooms") as Node3D
		if hub != null:
			global_position = hub.to_global(LOCKER_MOUNT)
			var second := get_script().new() as StaticBody3D
			second.position = to_local(hub.to_global(BRIEFING_MOUNT))
			add_child(second)

	add_to_group("lamp_blue")
	add_to_group("hub_props")
	add_to_group("interactable")

	var shape := BoxShape3D.new()
	shape.size = Vector3(DEPTH, PLATE.y, PLATE.z)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.x = -DEPTH * 0.5
	add_child(collision)

	_panel(PLATE, 0.0, STEEL)
	_panel(FRAME, PLATE.x, TEAM_BLUE)
	_lens = _panel(LENS, PLATE.x + FRAME.x, TEAM_BLUE)
	_lens.emission = GLOW
	_lens.emission_enabled = true

	_light = OmniLight3D.new()
	_light.position.x = -DEPTH - LIGHT_OFFSET
	_light.light_color = TEAM_BLUE
	_light.light_energy = LIGHT_ENERGY
	_light.omni_range = LIGHT_RANGE
	add_child(_light)


func interact(_player: Node = null) -> void:
	if is_instance_valid(_light) and _lens != null:
		_light.visible = not _light.visible
		_lens.emission_enabled = _light.visible


func _panel(size: Vector3, offset: float, color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	var box := BoxMesh.new()
	box.size = size
	box.material = material
	var panel := MeshInstance3D.new()
	panel.mesh = box
	panel.position.x = -offset - size.x * 0.5
	add_child(panel)
	return material
