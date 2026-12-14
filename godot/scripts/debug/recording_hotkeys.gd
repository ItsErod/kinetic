## Autoload or child node. F10 toggles recording, F11 replays newest.
extends Node

signal recording_saved(path: String)

const GROUP_NAME := "recording_hotkeys"
const REC_DIR := "user://recordings/"
const RECORDER_PATH := "res://scripts/debug/input_recorder.gd"

var _recorder: Node = null
var _recording := false
var _replaying := false
var _elapsed := 0.0
var _rec_dot: ColorRect = null
var _rec_label: Label = null
var _play_label: Label = null

func _ready() -> void:
	add_to_group(GROUP_NAME)
	if ResourceLoader.exists(RECORDER_PATH):
		var script := load(RECORDER_PATH)
		if script:
			_recorder = script.new()
			add_child(_recorder)
	_build_ui()

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 125
	add_child(layer)
	_rec_dot = ColorRect.new()
	_rec_dot.color = Color(1.0, 0.25, 0.2)
	_rec_dot.size = Vector2(10, 10)
	_rec_dot.position = Vector2(10, 10)
	_rec_dot.visible = false
	layer.add_child(_rec_dot)
	_rec_label = Label.new()
	_rec_label.position = Vector2(26, 8)
	_rec_label.text = "0:00"
	_rec_label.visible = false
	layer.add_child(_rec_label)
	_play_label = Label.new()
	_play_label.position = Vector2(10, 30)
	_play_label.text = "PLAY"
	_play_label.modulate = Color(0.25, 0.55, 1.0)
	_play_label.visible = false
	layer.add_child(_play_label)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F10:
			_toggle_recording()
		elif event.keycode == KEY_F11:
			_toggle_replay()

func _process(delta: float) -> void:
	if _recording:
		_elapsed += delta
		_rec_label.text = _format_time(_elapsed)
		_rec_dot.visible = true
		_rec_label.visible = true
	elif _replaying:
		_play_label.visible = true
	else:
		_rec_dot.visible = false
		_rec_label.visible = false
		_play_label.visible = false

func _toggle_recording() -> void:
	if _recorder == null:
		return
	if _recording:
		_recording = false
		_elapsed = 0.0
		if _recorder.has_method("stop_recording"):
			_recorder.stop_recording()
		_save_recording()
	else:
		_recording = true
		_elapsed = 0.0
		if _recorder.has_method("start_recording"):
			_recorder.start_recording()

func _toggle_replay() -> void:
	if _recorder == null:
		return
	if _replaying:
		_replaying = false
		if _recorder.has_method("stop_replay"):
			_recorder.stop_replay()
		_play_label.visible = false
	else:
		var path := _newest_recording()
		if path.is_empty():
			return
		if _recorder.has_method("load_from") and _recorder.load_from(path):
			if _recorder.has_method("start_replay") and "frames" in _recorder:
				_recorder.start_replay(_recorder.frames)
			_replaying = true
			_play_label.visible = true

func _save_recording() -> void:
	if _recorder == null or not _recorder.has_method("save_to"):
		return
	var path := REC_DIR + _timestamp() + ".json"
	if _recorder.save_to(path):
		recording_saved.emit(path)

func _newest_recording() -> String:
	var dir := DirAccess.open(REC_DIR)
	if dir == null:
		return ""
	var best := ""
	var best_time := -1.0
	dir.list_dir_begin()
	var file := dir.get_next()
	while file != "":
		if file.ends_with(".json") and not dir.current_is_dir():
			var t := _parse_time(file)
			if t > best_time:
				best_time = t
				best = REC_DIR + file
		file = dir.get_next()
	dir.list_dir_end()
	return best

func _timestamp() -> String:
	var t := Time.get_datetime_dict_from_system()
	return "%04d%02d%02d_%02d%02d%02d" % [t.year, t.month, t.day, t.hour, t.minute, t.second]

func _parse_time(file_name: String) -> float:
	var stem := file_name.left(file_name.length() - 5)
	if stem.length() < 15:
		return -1.0
	var s := stem.replace("_", "")
	if s.length() < 14:
		return -1.0
	var y := int(s.substr(0, 4))
	var mo := int(s.substr(4, 2))
	var d := int(s.substr(6, 2))
	var h := int(s.substr(8, 2))
	var mi := int(s.substr(10, 2))
	var se := int(s.substr(12, 2))
	return float(y * 10000000 + mo * 100000 + d * 1000 + h * 100 + mi * 10 + se)

func _format_time(t: float) -> String:
	var m := int(t) / 60
	var s := int(t) % 60
	return "%d:%02d" % [m, s]
