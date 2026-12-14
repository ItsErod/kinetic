## Ambient hub audio bed. Add as a child of the hub scene root (or any Node3D).
extends Node

var _player: AudioStreamPlayer
var _gen: AudioStreamGenerator
var _frames: int = 0
var _t: float = 0.0
var _rain: float = 1.0
var _vol_db: float = -12.0
var _hum_phase: float = 0.0
var _hum_phase2: float = 0.0
var _drift: float = 0.0
var _drift_target: float = 0.0
var _drift_timer: float = 0.0
var _bus: String = "Master"

func _ready() -> void:
	_bus = "Master"
	if AudioServer.get_bus_index("Ambient") >= 0:
		_bus = "Ambient"
	_gen = AudioStreamGenerator.new()
	_gen.mix_rate = 22050
	_gen.buffer_length = 0.5
	_player = AudioStreamPlayer.new()
	_player.stream = _gen
	_player.bus = _bus
	_player.volume_db = _vol_db
	_player.autoplay = true
	add_child(_player)
	_drift = 1.0
	_drift_target = 1.0
	_drift_timer = randf_range(2.0, 6.0)
	set_process(true)

func _process(delta: float) -> void:
	if _gen == null or _player == null:
		return
	_t += delta
	_drift_timer -= delta
	if _drift_timer <= 0.0:
		_drift_target = randf_range(0.55, 1.0)
		_drift_timer = randf_range(2.0, 6.0)
	_drift = lerp(_drift, _drift_target, delta * 0.4)
	var remaining: int = _gen.get_frames_available()
	var to_fill: int = mini(remaining, 2048)
	if to_fill <= 0:
		return
	var sr: float = float(_gen.mix_rate)
	var inv_sr: float = 1.0 / sr
	for i in to_fill:
		var sample := _make_sample(inv_sr)
		_gen.push_frame(Vector2(sample, sample))
	_frames += to_fill

func _make_sample(inv_sr: float) -> float:
	_hum_phase += 55.0 * inv_sr
	if _hum_phase >= TAU:
		_hum_phase -= TAU
	_hum_phase2 += 110.0 * inv_sr
	if _hum_phase2 >= TAU:
		_hum_phase2 -= TAU
	var noise: float = randf_range(-1.0, 1.0)
	var hum: float = sin(_hum_phase) * 0.06 * _drift + sin(_hum_phase2) * 0.03 * _drift
	var rain: float = noise * 0.04 * _rain
	return hum + rain

func set_volume_db(v: float) -> void:
	_vol_db = v
	if _player != null:
		_player.volume_db = v

func set_rain_amount(v: float) -> void:
	_rain = clampf(v, 0.0, 1.0)

func _exit_tree() -> void:
	set_process(false)
