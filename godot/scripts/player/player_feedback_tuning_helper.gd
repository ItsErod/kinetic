## Autoload or child of player; provides tunable feedback parameters and signals.
extends Node

signal feedback_adjusted(param_name: String, new_value: float)
signal feedback_scenario_changed(scenario: String)
signal feedback_reset()

@export var impact_shake: float = 0.15
@export var impact_shake_decay: float = 2.0
@export var recoil_kick: float = 0.05
@export var recoil_recovery: float = 1.5
@export var hit_flash_duration: float = 0.1
@export var hit_flash_color: Color = Color(1.0, 0.25, 0.2)
@export var damage_vignette: float = 0.3
@export var damage_vignette_decay: float = 1.0
@export var movement_sway: float = 0.02
@export var movement_sway_freq: float = 3.0
@export var jump_impulse_feedback: float = 0.1
@export var crouch_feedback_scale: float = 0.5
@export var reload_feedback_pulse: float = 0.2
@export var reload_feedback_freq: float = 4.0

var _scenarios: Dictionary = {
	"combat": {"impact_shake": 0.15, "recoil_kick": 0.05, "hit_flash_duration": 0.1},
	"exploration": {"impact_shake": 0.05, "recoil_kick": 0.02, "hit_flash_duration": 0.05},
	"stealth": {"impact_shake": 0.02, "recoil_kick": 0.01, "hit_flash_duration": 0.03},
}
var _current_scenario: String = "combat"
var _player: CharacterBody3D = null


func _ready() -> void:
	add_to_group("player_feedback_tuning")
	_player = get_tree().get_first_node_in_group("player")
	_apply_scenario(_current_scenario)


func adjust_param(param_name: String, new_value: float) -> void:
	if param_name in self:
		set(param_name, new_value)
	feedback_adjusted.emit(param_name, new_value)


func get_param(param_name: String) -> float:
	if param_name in self:
		return get(param_name)
	return 0.0


func set_scenario(scenario: String) -> void:
	if scenario in _scenarios:
		_current_scenario = scenario
		_apply_scenario(scenario)
		feedback_scenario_changed.emit(scenario)


func get_current_scenario() -> String:
	return _current_scenario


func reset_all() -> void:
	impact_shake = 0.15
	impact_shake_decay = 2.0
	recoil_kick = 0.05
	recoil_recovery = 1.5
	hit_flash_duration = 0.1
	damage_vignette = 0.3
	damage_vignette_decay = 1.0
	movement_sway = 0.02
	movement_sway_freq = 3.0
	jump_impulse_feedback = 0.1
	crouch_feedback_scale = 0.5
	reload_feedback_pulse = 0.2
	reload_feedback_freq = 4.0
	feedback_reset.emit()


func _apply_scenario(scenario: String) -> void:
	if not scenario in _scenarios:
		return
	var vals: Dictionary = _scenarios[scenario]
	for key: String in vals:
		if key in self:
			set(key, vals[key])
