## Autoload: add this script as an autoload named "FootstepPhase" in Project Settings.
extends Node

signal step(foot: String, strength: float)
signal landed(strength: float)

var stride_length: float = 2.2
var phase: float = 0.0
var on_floor_hint: bool = false
var speed_hint: float = 0.0
var fall_speed: float = 0.0
var auto_track: bool = false

var _slow_timer: float = 0.0
var _player: Node = null

func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player")

func _physics_process(delta: float) -> void:
	if auto_track and _player != null and is_instance_valid(_player):
		var vel: Vector3 = Vector3.ZERO
		if "velocity" in _player:
			vel = _player.velocity
		var on_floor: bool = false
		if _player.has_method("is_on_floor"):
			on_floor = _player.is_on_floor()
		advance(vel.length(), on_floor, delta)

func advance(speed: float, on_floor: bool, delta: float) -> void:
	speed_hint = speed
	on_floor_hint = on_floor

	if not on_floor:
		_slow_timer = 0.0
		return

	# Landed signal
	if not on_floor_hint:
		landed.emit(clampf(fall_speed / 9.4, 0.2, 1.0))
		fall_speed = 0.0

	# Reset phase if slow for half a second
	if speed < 0.3:
		_slow_timer += delta
		if _slow_timer >= 0.5:
			phase = 0.0
			_slow_timer = 0.0
		return
	_slow_timer = 0.0

	# Lerp stride length: 1.4 walking, 2.2 sprint
	var t: float = clampf(speed / 9.4, 0.0, 1.0)
	stride_length = lerpf(1.4, 2.2, t)

	var dist: float = speed * delta
	if dist <= 0.0:
		return

	var old_phase: float = phase
	phase += dist / stride_length

	if phase >= 1.0:
		phase -= floor(phase)
		# Check if we crossed 0.5 or 1.0/0.0
		if old_phase < 0.5 and phase >= 0.5:
			step.emit("right", clampf(speed / 9.4, 0.2, 1.0))
		if old_phase < 1.0 and phase >= 1.0:
			step.emit("left", clampf(speed / 9.4, 0.2, 1.0))
		# Handle multiple wraps
		while phase >= 1.0:
			phase -= 1.0
			step.emit("left", clampf(speed / 9.4, 0.2, 1.0))
		# Check 0.5 crossing after wrap
		if phase >= 0.5:
			step.emit("right", clampf(speed / 9.4, 0.2, 1.0))
	elif old_phase < 0.5 and phase >= 0.5:
		step.emit("right", clampf(speed / 9.4, 0.2, 1.0))

func reset() -> void:
	phase = 0.0
	_slow_timer = 0.0
	fall_speed = 0.0
