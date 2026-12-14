## Autoload or child node: BotAimModelTuningHelper
extends Node3D

signal aim_model_start(model_name: String)
signal aim_model_end(model_name: String)

@export var model_name: String = "default"
@export var aim_speed: float = 4.0
@export var aim_error_deg: float = 8.0
@export var reaction_time: float = 0.3
@export var burst_count: int = 3
@export var burst_pause: float = 0.8

const GROUP_NAME := "bot_aim_tuning"

var _active := false
var _model_id := 0

func _ready() -> void:
	add_to_group(GROUP_NAME)
	_model_id = randi()


func start_model() -> void:
	_active = true
	aim_model_start.emit(model_name)


func end_model() -> void:
	_active = false
	aim_model_end.emit(model_name)


func is_active() -> bool:
	return _active


func get_model_id() -> int:
	return _model_id


func adjust_aim_speed(delta: float) -> void:
	aim_speed = clampf(aim_speed + delta, 0.5, 20.0)


func adjust_aim_error(delta: float) -> void:
	aim_error_deg = clampf(aim_error_deg + delta, 0.0, 45.0)


func adjust_reaction_time(delta: float) -> void:
	reaction_time = clampf(reaction_time + delta, 0.0, 2.0)


func adjust_burst_count(delta: int) -> void:
	burst_count = clampi(burst_count + delta, 1, 10)


func adjust_burst_pause(delta: float) -> void:
	burst_pause = clampf(burst_pause + delta, 0.1, 3.0)


func reset_to_defaults() -> void:
	aim_speed = 4.0
	aim_error_deg = 8.0
	reaction_time = 0.3
	burst_count = 3
	burst_pause = 0.8


func get_settings() -> Dictionary:
	return {
		"name": model_name,
		"aim_speed": aim_speed,
		"aim_error_deg": aim_error_deg,
		"reaction_time": reaction_time,
		"burst_count": burst_count,
		"burst_pause": burst_pause,
	}


func apply_settings(data: Dictionary) -> void:
	if "name" in data:
		model_name = str(data["name"])
	if "aim_speed" in data:
		aim_speed = clampf(float(data["aim_speed"]), 0.5, 20.0)
	if "aim_error_deg" in data:
		aim_error_deg = clampf(float(data["aim_error_deg"]), 0.0, 45.0)
	if "reaction_time" in data:
		reaction_time = clampf(float(data["reaction_time"]), 0.0, 2.0)
	if "burst_count" in data:
		burst_count = clampi(int(data["burst_count"]), 1, 10)
	if "burst_pause" in data:
		burst_pause = clampf(float(data["burst_pause"]), 0.1, 3.0)


func get_all_helpers() -> Array:
	return get_tree().get_nodes_in_group(GROUP_NAME)


func find_helper_by_name(target: String) -> Node3D:
	for node in get_all_helpers():
		if node is Node3D and "model_name" in node and node.model_name == target:
			return node
	return null


func connect_to_events() -> void:
	var events := get_tree().get_first_node_in_group("game_events")
	if events == null:
		return
	if events.has_signal("bot_spawn") and not events.bot_spawn.is_connected(_on_bot_spawn):
		events.bot_spawn.connect(_on_bot_spawn)
	if events.has_signal("bot_despawn") and not events.bot_despawn.is_connected(_on_bot_despawn):
		events.bot_despawn.connect(_on_bot_despawn)


func _on_bot_spawn() -> void:
	start_model()


func _on_bot_despawn() -> void:
	end_model()
