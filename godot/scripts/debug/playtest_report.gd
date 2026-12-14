class_name PlaytestReport
extends RefCounted
## Collects JSON-compatible playtest results without scene or input dependencies.

var _moves: Array[Dictionary] = []
var _stuck: Array[Dictionary] = []
var _errors: Array[String] = []
var _frames: Array[float] = []


func add_move(name: String, ok: bool, note: String = "", peak_speed: float = 0.0) -> void:
	_moves.append({"name": name, "ok": ok, "note": note, "peak_speed": peak_speed})


func add_stuck(segment: String, pos: Vector3, seconds: float, state: String) -> void:
	_stuck.append({
		"segment": segment,
		"pos": {"x": pos.x, "y": pos.y, "z": pos.z},
		"seconds": seconds,
		"state": state,
	})


func add_error(text: String) -> void:
	_errors.append(text)


func add_frame(delta_ms: float) -> void:
	if is_finite(delta_ms) and delta_ms >= 0.0:
		_frames.append(delta_ms)


func build() -> Dictionary:
	var sorted: Array[float] = _frames.duplicate()
	sorted.sort()
	var count: int = sorted.size()
	var frame: Dictionary = {
		"avg_ms": 0.0,
		"p95_ms": 0.0,
		"p99_ms": 0.0,
		"worst_ms": 0.0,
		"low1_fps": 0.0,
		"frames": count,
	}
	if count > 0:
		var total: float = 0.0
		for sample in sorted:
			total += sample
		# Nearest-rank percentiles, matching the existing performance probe.
		var p95: float = sorted[clampi(ceili(count * 0.95) - 1, 0, count - 1)]
		var p99: float = sorted[clampi(ceili(count * 0.99) - 1, 0, count - 1)]
		frame["avg_ms"] = total / float(count)
		frame["p95_ms"] = p95
		frame["p99_ms"] = p99
		frame["worst_ms"] = sorted[count - 1]
		frame["low1_fps"] = 1000.0 / p99 if p99 > 0.0 else 0.0
	return {
		"moves": _moves.duplicate(true),
		"stuck": _stuck.duplicate(true),
		"frame": frame,
		"errors": _errors.duplicate(),
	}


func save(path: String) -> Error:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_line(JSON.stringify(build(), "\t"))
	file.flush()
	var result: Error = file.get_error()
	file.close()
	return result
