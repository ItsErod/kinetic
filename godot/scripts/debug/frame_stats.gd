## Autoload: add as singleton "FrameStats" in Project Settings.
extends Node

signal report_saved(path: String)

const MAX_SAMPLES := 36000
const SAVE_INTERVAL := 120.0
const WARMUP_FRAMES := 120
const KEEP_FILES := 40

var _samples: PackedFloat32Array = PackedFloat32Array()
var _head := 0
var _count := 0
var _frame := 0
var _elapsed := 0.0
var _started := Time.get_datetime_dict_from_system()
var _last_save := 0.0
var _enabled := true
var _saved_final := false


func _ready() -> void:
	add_to_group("frame_stats")
	if DisplayServer.get_name() == "headless" and not _has_arg("--perf-report"):
		_enabled = false
		set_process(false)
	get_tree().root.connect("tree_exiting", _on_tree_exiting)


func _process(delta: float) -> void:
	if not _enabled:
		return
	_frame += 1
	_elapsed += delta
	if _frame > WARMUP_FRAMES:
		_push(delta * 1000.0)
	if _elapsed - _last_save >= SAVE_INTERVAL:
		_last_save = _elapsed
		_save()


func _push(v: float) -> void:
	if _count < MAX_SAMPLES:
		_samples.append(v)
		_count += 1
	else:
		_samples[_head] = v
		_head = (_head + 1) % MAX_SAMPLES


func get_report() -> Dictionary:
	var sorted := _sorted()
	var n := sorted.size()
	var avg := 0.0
	var worst := 0.0
	var hitches := 0
	var hitches_100 := 0
	var slow_sum := 0.0
	var slow_n := 0
	for i in n:
		avg += sorted[i]
		if sorted[i] > worst:
			worst = sorted[i]
		if sorted[i] > 33.3:
			hitches += 1
		if sorted[i] > 100.0:
			hitches_100 += 1
		if i >= int(n * 0.99):
			slow_sum += sorted[i]
			slow_n += 1
	avg /= maxf(float(n), 1.0)
	var low1 := slow_sum / maxf(float(slow_n), 1.0)
	return {
		"version": ProjectSettings.get_setting("application/config/version", ""),
		"built_sha": _read_sha(),
		"frames": n,
		"avg_ms": avg,
		"p50_ms": percentile(sorted, 0.50),
		"p95_ms": percentile(sorted, 0.95),
		"p99_ms": percentile(sorted, 0.99),
		"low1_ms": low1,
		"worst_ms": worst,
		"hitches": hitches,
		"hitches_100": hitches_100,
		"fps_avg": 1000.0 / avg if avg > 0.0 else 0.0,
		"duration_s": _elapsed,
		"scene": _scene_name(),
		"gpu": RenderingServer.get_video_adapter_name(),
		"os": OS.get_name(),
		"started_at": _iso(_started),
	}


func reset() -> void:
	_samples = PackedFloat32Array()
	_head = 0
	_count = 0
	_frame = 0
	_elapsed = 0.0
	_last_save = 0.0
	_started = Time.get_datetime_dict_from_system()


func _sorted() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in _count:
		out.append(_samples[i])
	out.sort()
	return out


static func percentile(sorted: PackedFloat32Array, p: float) -> float:
	if sorted.is_empty():
		return 0.0
	var idx := int(float(sorted.size() - 1) * p)
	return sorted[clampi(idx, 0, sorted.size() - 1)]


func _scene_name() -> String:
	if not is_inside_tree() or get_tree().current_scene == null:
		return ""
	return str(get_tree().current_scene.name)


func _save() -> void:
	if not _enabled or _saved_final:
		return
	if not is_inside_tree():
		_saved_final = true
	var dir := "user://perf"
	DirAccess.make_dir_recursive_absolute(dir)
	var stamp := _stamp(_started)
	var path := dir + "/" + stamp + ".json"
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(get_report()))
		f.close()
		emit_signal("report_saved", path)
		_prune(dir)
		if DisplayServer.get_name() == "headless" and _has_arg("--perf-report"):
			print("PERF_REPORT " + JSON.stringify(get_report()))


func _prune(dir: String) -> void:
	var files: Array[String] = []
	var d := DirAccess.open(dir)
	if d:
		d.list_dir_begin()
		var name := d.get_next()
		while name != "":
			if not d.current_is_dir() and name.ends_with(".json"):
				files.append(name)
			name = d.get_next()
	files.sort()
	while files.size() > KEEP_FILES:
		DirAccess.remove_absolute(dir + "/" + files.pop_front())


func _on_tree_exiting() -> void:
	_save()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		_save()


func _read_sha() -> String:
	var f := FileAccess.open("res://build_info.json", FileAccess.READ)
	if not f:
		return ""
	var txt := f.get_as_text()
	f.close()
	var data = JSON.parse_string(txt)
	if typeof(data) == TYPE_DICTIONARY and "sha" in data:
		return str(data["sha"])
	return ""


func _has_arg(a: String) -> bool:
	for arg in OS.get_cmdline_user_args():
		if arg == a:
			return true
	return false


func _stamp(d: Dictionary) -> String:
	return "%04d%02d%02d_%02d%02d%02d" % [d.year, d.month, d.day, d.hour, d.minute, d.second]


func _iso(d: Dictionary) -> String:
	return "%04d-%02d-%02dT%02d:%02d:%02d" % [d.year, d.month, d.day, d.hour, d.minute, d.second]
