## Autoload or child of root; group "killcam".
class_name KillcamStub
extends Node

signal playback_started
signal playback_finished

const BUFFER_SECONDS: float = 5.0
const SAMPLE_INTERVAL: float = 0.05
const PLAYBACK_SECONDS: float = 3.0

var _tracked: Array[Node3D] = []
var _buffers: Dictionary = {}
var _snapshot: Array = []
var _playback_active: bool = false
var _playback_time: float = 0.0
var _original_cam: Camera3D = null
var _cam: Camera3D = null
var _sample_timer: float = 0.0
var _last_sample_time: float = -1.0

func _ready() -> void:
	add_to_group("killcam")
	_rebuild_tracked()
	if _cam == null:
		_cam = Camera3D.new()
		_cam.enabled = false
		add_child(_cam)

func _process(delta: float) -> void:
	_sample_timer += delta
	if _sample_timer >= SAMPLE_INTERVAL:
		_sample_timer = 0.0
		_sample()
	if _playback_active:
		_playback_time += delta
		_update_playback()
		if _playback_time >= PLAYBACK_SECONDS:
			_finish_playback()

func _rebuild_tracked() -> void:
	_tracked.clear()
	var nodes := get_tree().get_nodes_in_group("killcam_track")
	for n in nodes:
		if n is Node3D:
			_tracked.append(n)
			if not _buffers.has(n):
				_buffers[n] = []

func _sample() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	if _last_sample_time < 0.0:
		_last_sample_time = t
	_rebuild_tracked()
	for n in _tracked:
		var buf: Array = _buffers[n]
		buf.append([t, n.global_transform])
		while buf.size() > 0 and t - buf[0][0] > BUFFER_SECONDS:
			buf.pop_front()

func on_kill(killer: Node3D, victim: Node3D) -> void:
	if killer == null:
		return
	if not _buffers.has(killer):
		_rebuild_tracked()
	if not _buffers.has(killer):
		return
	_snapshot = _buffers[killer].duplicate()
	begin_playback()

func begin_playback() -> void:
	if _snapshot.is_empty():
		return
	_playback_active = true
	_playback_time = 0.0
	_original_cam = get_tree().get_first_node_in_group("camera")
	if _original_cam == null:
		_original_cam = get_tree().get_first_node_in_group("player")
	if _original_cam is Camera3D:
		_original_cam.enabled = false
	_cam.enabled = true
	playback_started.emit()

func skip() -> void:
	if _playback_active:
		_finish_playback()

func _finish_playback() -> void:
	_playback_active = false
	_cam.enabled = false
	if _original_cam is Camera3D:
		_original_cam.enabled = true
	playback_finished.emit()

func _update_playback() -> void:
	if _snapshot.is_empty():
		return
	var t0: float = _snapshot[0][0]
	var t1: float = _snapshot[_snapshot.size() - 1][0]
	var span: float = maxf(t1 - t0, 0.001)
	var target_t: float = t0 + (_playback_time / PLAYBACK_SECONDS) * span
	var idx := _find_index(_snapshot, target_t)
	var tf: Transform3D = _snapshot[idx][1]
	_cam.global_transform = tf

func _find_index(arr: Array, t: float) -> int:
	var lo := 0
	var hi := arr.size() - 1
	if hi < 0:
		return 0
	while lo < hi:
		var mid := (lo + hi) / 2
		if arr[mid][0] < t:
			lo = mid + 1
		else:
			hi = mid
	return lo
