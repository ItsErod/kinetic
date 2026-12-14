## Autoload: PlayerFeedback (add as autoload in project settings)
extends Node

@export var success_color: Color = Color(0.2, 0.9, 0.3, 1.0)
@export var error_color: Color = Color(1.0, 0.25, 0.2, 1.0)
@export var info_color: Color = Color(0.25, 0.55, 1.0, 1.0)
@export var warning_color: Color = Color(1.0, 0.8, 0.2, 1.0)
@export var display_duration: float = 3.0
@export var max_messages: int = 5

var _panel: Panel
var _labels: Array[Label] = []
var _queue: Array[String] = []
var _active: Array[String] = []
var _timers: Array[Timer] = []

func _ready() -> void:
	_build_ui()
	add_to_group("player_feedback")

func _build_ui() -> void:
	_panel = Panel.new()
	_panel.name = "FeedbackPanel"
	_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_panel.position = Vector2(0, 60)
	_panel.size = Vector2(400, 200)
	_panel.modulate = Color(0.06, 0.07, 0.09, 0.85)
	get_tree().root.add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.name = "FeedbackVBox"
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.alignment = BoxContainer.ALIGNMENT_END
	_panel.add_child(vbox)

	for i in range(max_messages):
		var lbl := Label.new()
		lbl.name = "Msg" + str(i)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.custom_minimum_size = Vector2(380, 24)
		lbl.visible = false
		vbox.add_child(lbl)
		_labels.append(lbl)

func show_message(text: String, type: String = "info") -> void:
	if _active.size() >= max_messages:
		_remove_oldest()
	_active.append(text)
	_update_display(type)
	_start_timer()

func show_success(text: String) -> void:
	show_message(text, "success")

func show_error(text: String) -> void:
	show_message(text, "error")

func show_info(text: String) -> void:
	show_message(text, "info")

func show_warning(text: String) -> void:
	show_message(text, "warning")

func clear_all() -> void:
	_active.clear()
	_queue.clear()
	for lbl in _labels:
		lbl.visible = false
		lbl.text = ""
	for t in _timers:
		if is_instance_valid(t):
			t.stop()
	_timers.clear()

func _update_display(type: String) -> void:
	var col := info_color
	match type:
		"success":
			col = success_color
		"error":
			col = error_color
		"warning":
			col = warning_color
		_:
			col = info_color
	for i in range(_labels.size()):
		if i < _active.size():
			_labels[i].visible = true
			_labels[i].text = _active[i]
			_labels[i].modulate = col
		else:
			_labels[i].visible = false
			_labels[i].text = ""

func _start_timer() -> void:
	for t in _timers:
		if is_instance_valid(t):
			t.stop()
	_timers.clear()
	var timer := Timer.new()
	timer.wait_time = display_duration
	timer.one_shot = true
	timer.timeout.connect(_on_timer_timeout)
	add_child(timer)
	_timers.append(timer)
	timer.start()

func _on_timer_timeout() -> void:
	if _active.size() > 0:
		_active.pop_back()
		_update_display("info")
		if _active.size() > 0:
			_start_timer()
		else:
			for lbl in _labels:
				lbl.visible = false
				lbl.text = ""

func _remove_oldest() -> void:
	if _active.size() > 0:
		_active.pop_front()
		_update_display("info")
