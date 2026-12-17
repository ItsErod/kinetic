extends "res://scripts/props/drone.gd"

const TEAM_RED := Color(0.69, 0.16, 0.16)
const LOCKER_FLOOR := Vector3(-42, 0, -36)
const BRIEFING_FLOOR := Vector3(-42, 0, -21)
const BODY_HEIGHT := 0.14
const TARGET_SIZE := Vector3(
	(DroneMesh.ROTOR_OFFSET.x + DroneMesh.RING_RADIUS) * 2.0,
	BODY_HEIGHT + DroneMesh.HOVER_HEIGHT * 2.0,
	(DroneMesh.ROTOR_OFFSET.z + DroneMesh.RING_RADIUS) * 2.0
)

var prompt_text := "Press E to toggle red drone light"
var _light: OmniLight3D
var _lamp: StandardMaterial3D


func _ready() -> void:
	super._ready()
	add_to_group("drone_red")
	add_to_group("interactable")

	# The base drone shares the cover finish with the camera and rotor guards.
	var cover := find_child("Cover", true, false) as MeshInstance3D
	if cover != null:
		var paint := cover.material_override as StandardMaterial3D
		if paint != null:
			paint.albedo_color = TEAM_RED

	_light = find_child("WorkLight", true, false) as OmniLight3D
	var lamp := find_child("Lamp", true, false) as MeshInstance3D
	if lamp != null:
		_lamp = lamp.material_override as StandardMaterial3D

	var body := StaticBody3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = TARGET_SIZE
	var collision := CollisionShape3D.new()
	collision.shape = bounds
	collision.position.y = FLIGHT_HEIGHT
	body.add_child(collision)
	add_child(body)

	# An unpositioned hub part supplies both rooms. Keep explicit placements intact.
	if position == Vector3.ZERO:
		var hub := get_tree().get_first_node_in_group("hub_rooms") as Node3D
		if hub != null:
			global_position = hub.to_global(LOCKER_FLOOR)
			var second := get_script().new() as Node3D
			second.position = to_local(hub.to_global(BRIEFING_FLOOR))
			add_child(second)


func interact(_player: Node = null) -> void:
	if is_instance_valid(_light):
		_light.visible = not _light.visible
		if _lamp != null:
			_lamp.emission_enabled = _light.visible
