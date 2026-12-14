extends Control

## Tablet page: audio settings

const BG_COLOR = Color(0.02, 0.04, 0.07)
const PANEL_COLOR = Color(0.06, 0.08, 0.11, 0.9)
const TEXT_COLOR = Color(0.92, 0.94, 0.96)
const MUTED_COLOR = Color(0.55, 0.6, 0.66)
const RED_COLOR = Color(1.0, 0.25, 0.2)
const BLUE_COLOR = Color(0.25, 0.55, 1.0)
const CYAN_COLOR = Color(0.3, 0.9, 1.0)
const AMBER_COLOR = Color(1.0, 0.75, 0.2)

const CFG_PATH := "user://settings.cfg"
const SECTION := "tablet_settings"
const MIN_DB := -40.0
const MAX_DB := 6.0
const MUTE_DB := -80.0
const KEYS := ["master_db", "sfx_db", "music_db"]
const LABELS := ["MASTER VOLUME", "SFX VOLUME", "MUSIC VOLUME", "TEST TONE"]
const DEFAULTS := {"master_db": 0.0, "sfx_db": 0.0, "music_db": -6.0}

signal setting_changed(key: String, value: Variant)

var page_title := "AUDIO"
var selected_row := 0
var settings_store = null
var values := {}
var _rows: Array = []  # each: {"panel", "fill", "percent"}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if ResourceLoader.exists("res://scripts/tablet/settings_store.gd"):
		settings_store = load("res://scripts/tablet/settings_store.gd").new()

	var config := ConfigFile.new()
	config.load(CFG_PATH)
	for key in KEYS:
		values[key] = float(config.get_value(SECTION, key, DEFAULTS[key]))

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(vbox)
	for i in range(LABELS.size()):
		_rows.append(_create_row(vbox, LABELS[i], i))
	refresh()


func _create_row(parent: Control, label: String, index: int) -> Dictionary:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_entered.connect(_on_row_hovered.bind(index))
	panel.gui_input.connect(_on_row_input.bind(index, panel))
	parent.add_child(panel)

	var row := VBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)

	var label_text := Label.new()
	label_text.text = label
	label_text.add_theme_color_override("font_color", TEXT_COLOR)
	label_text.add_theme_font_size_override("font_size", 22)
	row.add_child(label_text)

	var track := ColorRect.new()
	track.custom_minimum_size = Vector2(0, 30)
	track.color = MUTED_COLOR
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(track)

	var fill := ColorRect.new()
	fill.color = CYAN_COLOR
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(fill)

	var percent_label := Label.new()
	percent_label.text = "PRESS ACCEPT" if index >= KEYS.size() else "0%"
	percent_label.add_theme_color_override("font_color", TEXT_COLOR)
	percent_label.add_theme_font_size_override("font_size", 22)
	row.add_child(percent_label)

	if index >= KEYS.size():
		track.visible = false
	return {"panel": panel, "style": style, "track": track, "fill": fill, "percent": percent_label}


func refresh() -> void:
	for i in range(_rows.size()):
		var r: Dictionary = _rows[i]
		r["style"].bg_color = PANEL_COLOR.lightened(0.15) if i == selected_row else PANEL_COLOR
		if i >= KEYS.size():
			continue
		var db: float = values[KEYS[i]]
		var pct: float = clampf(inverse_lerp(MIN_DB, MAX_DB, db), 0.0, 1.0)
		if db <= MUTE_DB:
			pct = 0.0
		r["percent"].text = "MUTED" if db <= MUTE_DB else str(roundi(pct * 100.0)) + "%"
		var fill: ColorRect = r["fill"]
		fill.color = RED_COLOR if db <= MUTE_DB else CYAN_COLOR
		fill.anchor_top = 0.0
		fill.anchor_bottom = 1.0
		fill.anchor_left = 0.0
		fill.anchor_right = pct
		fill.offset_left = 0.0
		fill.offset_right = 0.0
		fill.offset_top = 0.0
		fill.offset_bottom = 0.0


func handle_action(action: String) -> bool:
	match action:
		"up":
			selected_row = (selected_row - 1 + _rows.size()) % _rows.size()
			refresh()
			return true
		"down":
			selected_row = (selected_row + 1) % _rows.size()
			refresh()
			return true
		"left":
			if selected_row < KEYS.size():
				_change_value(selected_row, -5.0)
				return true
		"right":
			if selected_row < KEYS.size():
				_change_value(selected_row, 5.0)
				return true
		"accept":
			if selected_row < KEYS.size():
				_toggle_mute(selected_row)
			else:
				_play_test_tone()
			return true
		"back":
			return false
	return false


func _change_value(index: int, delta: float) -> void:
	var key: String = KEYS[index]
	var db: float = values[key]
	if db <= MUTE_DB:
		db = MIN_DB
	_set_value(key, clampf(db + delta, MIN_DB, MAX_DB))


func _toggle_mute(index: int) -> void:
	var key: String = KEYS[index]
	_set_value(key, 0.0 if values[key] <= MUTE_DB else MUTE_DB)


func _set_value(key: String, db: float) -> void:
	values[key] = db
	refresh()
	_save_setting(key, db)
	setting_changed.emit(key, db)


func _save_setting(key: String, value: float) -> void:
	var config := ConfigFile.new()
	config.load(CFG_PATH)
	config.set_value(SECTION, key, value)
	config.save(CFG_PATH)
	if settings_store != null and settings_store.has_method("apply_key") and is_inside_tree():
		settings_store.apply_key(get_tree(), key, value)


func _on_row_hovered(index: int) -> void:
	selected_row = index
	refresh()


func _on_row_input(event: InputEvent, index: int, panel: Control) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	selected_row = index
	if index >= KEYS.size():
		_play_test_tone()
		return
	var w: float = maxf(panel.size.x, 1.0)
	var t: float = clampf(event.position.x / w, 0.0, 1.0)
	_set_value(KEYS[index], lerpf(MIN_DB, MAX_DB, t))


func _play_test_tone() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = 44100.0
	gen.buffer_length = 0.5
	var player := AudioStreamPlayer.new()
	player.stream = gen
	add_child(player)
	player.play()
	var playback := player.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback != null:
		var frames := int(gen.mix_rate * 0.25)
		for i in range(mini(frames, playback.get_frames_available())):
			var t := float(i) / gen.mix_rate
			var env := minf(1.0, minf(t, 0.25 - t) * 50.0)
			var s := sin(t * TAU * 440.0) * 0.3 * env
			playback.push_frame(Vector2(s, s))
	get_tree().create_timer(0.3).timeout.connect(player.queue_free)
