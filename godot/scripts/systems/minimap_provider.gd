## Autoload or child node; group minimap_provider.
class_name MinimapProvider
extends Node

signal blips_updated(blips: Array)

const REFRESH_INTERVAL: float = 0.1
const ENEMY_VISIBLE_WINDOW_MSEC: float = 2000.0

var _timer: Timer
var _blips: Array = []

func _ready() -> void:
	add_to_group("minimap_provider")
	_timer = Timer.new()
	_timer.wait_time = REFRESH_INTERVAL
	_timer.one_shot = false
	_timer.timeout.connect(_on_timer_timeout)
	add_child(_timer)
	_timer.start()

func _on_timer_timeout() -> void:
	_refresh()

func _refresh() -> void:
	var center: Vector3 = Vector3.ZERO
	var radius: float = 100.0
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player is Node3D:
		center = player.global_position
		if "radius" in player:
			radius = float(player.radius)
	_blips = get_blips(center, radius)
	blips_updated.emit(_blips)

func get_blips(center: Vector3, radius: float) -> Array:
	var result: Array = []
	var now_msec: float = Time.get_ticks_msec()
	var nodes: Array = get_tree().get_nodes_in_group("minimap_blip")
	for node in nodes:
		if not (node is Node3D):
			continue
		var n3d: Node3D = node
		var pos: Vector3 = n3d.global_position
		var dist: float = pos.distance_to(center)
		if dist > radius:
			continue
		var kind: String = "unknown"
		if "kind" in n3d:
			kind = str(n3d.kind)
		var team: String = ""
		if "team" in n3d:
			team = str(n3d.team)
		var heading: float = 0.0
		if n3d is CharacterBody3D:
			heading = n3d.rotation.y
		elif n3d is RigidBody3D:
			heading = n3d.rotation.y
		elif n3d is StaticBody3D:
			heading = n3d.rotation.y
		var visible_flag: bool = true
		if team == "red" or team == "blue":
			var last_fired_msec: float = -1.0
			if n3d.metadata.has("last_fired_msec"):
				last_fired_msec = float(n3d.metadata["last_fired_msec"])
			if last_fired_msec < 0.0 or (now_msec - last_fired_msec) > ENEMY_VISIBLE_WINDOW_MSEC:
				visible_flag = false
		var pos2d: Vector2 = world_to_map(pos, center, radius)
		var entry: Dictionary = {
			"kind": kind,
			"team": team,
			"position2d": pos2d,
			"heading": heading,
			"visible": visible_flag,
		}
		result.append(entry)
	return result

func world_to_map(pos: Vector3, center: Vector3, radius: float) -> Vector2:
	if radius <= 0.0:
		return Vector2.ZERO
	var dx: float = pos.x - center.x
	var dz: float = pos.z - center.z
	var nx: float = dx / radius
	var ny: float = dz / radius
	return Vector2(clampf(nx, -1.0, 1.0), clampf(ny, -1.0, 1.0))
