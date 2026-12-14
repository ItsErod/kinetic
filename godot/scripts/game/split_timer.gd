extends Node
## Wire: add as a child of the game root (or autoload). It joins group "split_timer".

const BEST_FILE := "user://splits.cfg"
const GATE_GROUP := "split_timer_gates"
const PLAYER_GROUP := "player"
const RESTART_ACTION := "restart_run"
const RESTART_KEY := KEY_T

var _running := false
var _start_time := 0.0
var _last_split_time := 0.0
var _split_index := 0
var _current_time := 0.0
var _best_splits: Array = []
var _gates: Array = []

var _hud: CanvasLayer
var _time_label: Label
var _delta_label: Label
var _panel: Panel

func _ready() -> void:
	add_to_group("split_timer")
	_register_restart_action()
	_build_hud()
	_load_best()
	_connect_existing_gates()
	_update_hud()

func _process(_delta: float) -> void:
	if _running:
		_current_time = Time.get_ticks_msec() / 1000.0 - _start_time
		_update_hud()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(RESTART_ACTION):
		reset()

func start_run() -> void:
	_running = true
	_start_time = Time.get_ticks_msec() / 1000.0
	_last_split_time = 0.0
	_split_index = 0
	_current_time = 0.0
	_update_hud()

func checkpoint() -> void:
	if not _running:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var split := now - _start_time
	_last_split_time = now
	_split_index += 1
	_current_time = split
	_update_hud()

func finish() -> void:
	if not _running:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var total := now - _start_time
	_current_time = total
	_running = false
	_update_hud()

func reset() -> void:
	_running = false
	_start_time = 0.0
	_last_split_time = 0.0
	_split_index = 0
	_current_time = 0.0
	_update_hud()

func register_gate_area(area: Area3D, index: int) -> void:
	if area == null:
		return
	if not area.is_in_group(GATE_GROUP):
		area.add_to_group(GATE_GROUP)
	_connect_gate(area, index)
	_gates.append(area)

func _connect_gate(area: Area3D, index: int) -> void:
	if area.body_entered.is_connected(_on_gate_body_entered):
		return
	area.body_entered.connect(_on_gate_body_entered)
	if "gate_index" in area:
		area.gate_index = index

func _connect_existing_gates() -> void:
	for node in get_tree().get_nodes_in_group(GATE_GROUP):
		if node is Area3D:
			var area := node as Area3D
			var idx := 0
			if "gate_index" in area:
				idx = int(area.gate_index)
			_connect_gate(area, idx)
			_gates.append(area)

func _on_gate_body_entered(body: Node) -> void:
	if body == null:
		return
	if not body.is_in_group(PLAYER_GROUP):
		return
	if not _running:
		return
	checkpoint()

func _register_restart_action() -> void:
	if not InputMap.has_action(RESTART_ACTION):
		InputMap.add_action(RESTART_ACTION)
	var ev := InputEventKey.new()
	ev.physical_keycode = RESTART_KEY
	if not InputMap.action_has_event(RESTART_ACTION, ev):
		InputMap.action_add_event(RESTART_ACTION, ev)

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.name = "SplitTimerHUD"
	add_child(_hud)

	_panel = Panel.new()
	_panel.name = "Panel"
	_panel.position = Vector2(16, 16)
	_panel.size = Vector2(260, 96)
	_hud.add_child(_panel)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.07, 0.09, 0.85)
	style.border_color = Color(1.0, 0.25, 0.2, 0.6)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	_panel.add_theme_stylebox_override("panel", style)

	_time_label = Label.new()
	_time_label.name = "TimeLabel"
	_time_label.position = Vector2(12, 10)
	_time_label.size = Vector2(236, 28)
	_time_label.text = "0.00"
	_time_label.add_theme_font_size_override("font_size", 22)
	_time_label.add_theme_color_override("font_color", Color(0.92, 0.93, 0.95))
	_panel.add_child(_time_label)

	_delta_label = Label.new()
	_delta_label.name = "DeltaLabel"
	_delta_label.position = Vector2(12, 44)
	_delta_label.size = Vector2(236, 24)
	_delta_label.text = "best: --"
	_delta_label.add_theme_font_size_override("font_size", 16)
	_delta_label.add_theme_color_override("font_color", Color(0.92, 0.93, 0.95))
	_panel.add_child(_delta_label)

func _update_hud() -> void:
	if _hud == null:
		return
	_time_label.text = _format_time(_current_time)
	var best: float = -1.0
	if _split_index < _best_splits.size():
		best = _best_splits[_split_index]
	if best < 0.0:
		_delta_label.text = "best: --"
		_delta_label.add_theme_color_override("font_color", Color(0.92, 0.93, 0.95))
		return
	var delta: float = _current_time - best
	var sign := "+" if delta >= 0.0 else "-"
	_delta_label.text = "best: %s%.2f" % [sign, absf(delta)]
	if delta <= 0.0:
		_delta_label.add_theme_color_override("font_color", Color(0.45, 0.65, 0.35))
	else:
		_delta_label.add_theme_color_override("font_color", Color(1.0, 0.25, 0.2))

func _format_time(t: float) -> String:
	var total_ms := int(round(t * 1000.0))
	var ms := total_ms % 1000
	var total_s := total_ms / 1000
	var s := total_s % 60
	var m := total_s / 60
	return "%02d:%02d.%03d" % [m, s, ms]

func _load_best() -> void:
	_best_splits = []
	if not FileAccess.file_exists(BEST_FILE):
		return
	var cfg := ConfigFile.new()
	if cfg.load(BEST_FILE) == OK:
		var count := int(cfg.get_value("splits", "count", 0))
		for i in range(count):
			_best_splits.append(float(cfg.get_value("splits", "split_%d" % i, -1.0)))

func _save_best() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("splits", "count", _best_splits.size())
	for i in range(_best_splits.size()):
		cfg.set_value("splits", "split_%d" % i, _best_splits[i])
	cfg.save(BEST_FILE)

func _free_hud() -> void:
	if _hud != null:
		_hud.queue_free()
		_hud = null
