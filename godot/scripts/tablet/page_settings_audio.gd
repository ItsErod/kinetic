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

var page_title = "AUDIO"
var selected_row = -1
var rows = []
var settings_store = null

signal setting_changed(key: String, value)

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var vbox := VBoxContainer.new()
	add_child(vbox)
	
	# Load settings
	var config = ConfigFile.new()
	if not FileAccess.file_exists(user://settings.cfg):
		config.save(user://settings.cfg)
	config.load(user://settings.cfg)
	
	var master_db = config.get_value("tablet_settings", "master_db", 0.0)
	var sfx_db = config.get_value("tablet_settings", "sfx_db", 0.0)
	var music_db = config.get_value("tablet_settings", "music_db", -6.0)
	
	# Create UI elements
	rows.append(_create_row(vbox, "MASTER VOLUME", master_db))
	rows.append(_create_row(vbox, "SFX VOLUME", sfx_db))
	rows.append(_create_row(vbox, "MUSIC VOLUME", music_db))
	
	_create_test_tone_row(vbox)
	
	# Connect signals
	for row in rows:
		row.connect("mouse_entered", self, "_on_mouse_entered")
		row.connect("mouse_exited", self, "_on_mouse_exited")
		row.connect("gui_input", self, "_on_gui_input")
	
	# Check for settings store
	if ResourceLoader.exists("res://scripts/tablet/settings_store.gd"):
		settings_store = load("res://scripts/tablet/settings_store.gd").new()
	
	refresh()

func refresh() -> void:
	for i in range(rows.size()):
		rows[i].update_value()

func handle_action(action: String) -> bool:
	match action:
		"up":
			selected_row -= 1
			if selected_row < 0:
				selected_row = rows.size() - 1
			refresh()
			return true
		"down":
			selected_row += 1
			if selected_row >= rows.size():
				selected_row = 0
			refresh()
			return true
		"left":
			if selected_row != -1:
				rows[selected_row].change_value(-5.0)
				return true
		"right":
			if selected_row != -1:
				rows[selected_row].change_value(5.0)
				return true
		"accept":
			if selected_row != -1:
				rows[selected_row].toggle_mute()
				return true
		"back":
			return false
	return false

func _create_row(parent: Control, label: String, db: float) -> VBoxContainer:
	var row := VBoxContainer.new()
	row.add_theme_color_override("bg_color", PANEL_COLOR)
	parent.add_child(row)
	
	var label_text := Label.new()
	label_text.text = label
	label_text.add_theme_color_override("font_color", TEXT_COLOR)
	label_text.add_theme_font_size_override("font_size", 22)
	row.add_child(label_text)
	
	var track := ColorRect.new()
	track.rect_min_size = Vector2i(0, 30)
	track.add_theme_color_override("bg_color", MUTED_COLOR)
	row.add_child(track)
	
	var percent_label := Label.new()
	percent_label.text = "0%"
	percent_label.add_theme_color_override("font_color", TEXT_COLOR)
	percent_label.add_theme_font_size_override("font_size", 22)
	row.add_child(percent_label)
	
	row.db = db
	row.track = track
	row.percent_label = percent_label
	
	func update_value():
		var percent = inverse_lerp(-40.0, 6.0, row.db) * 100.0
		if percent < 0.0:
			percent = 0.0
		row.percent_label.text = str(round(percent)) + "%"
		row.track.rect_position.x = (percent / 100.0) * row.track.rect_size.x
		row.track.add_theme_color_override("bg_color", row.db == -80.0 ? RED_COLOR : CYAN_COLOR)
	
	func change_value(delta: float):
		row.db += delta
		if row.db > 6.0:
			row.db = 6.0
		elif row.db < -80.0:
			row.db = -80.0
		update_value()
		emit_signal("setting_changed", label.to_lower().replace(" ", "_"), row.db)
		_save_setting(label.to_lower().replace(" ", "_"), row.db)
	
	func toggle_mute():
		if row.db != -80.0:
			row.db = -80.0
		else:
			row.db = 0.0
		update_value()
		emit_signal("setting_changed", label.to_lower().replace(" ", "_"), row.db)
		_save_setting(label.to_lower().replace(" ", "_"), row.db)
	
	row.update_value = update_value
	row.change_value = change_value
	row.toggle_mute = toggle_mute
	
	return row

func _create_test_tone_row(parent: Control) -> VBoxContainer:
	var row := VBoxContainer.new()
	row.add_theme_color_override("bg_color", PANEL_COLOR)
	parent.add_child(row)
	
	var label_text := Label.new()
	label_text.text = "TEST TONE"
	label_text.add_theme_color_override("font_color", TEXT_COLOR)
	label_text.add_theme_font_size_override("font_size", 22)
	row.add_child(label_text)
	
	var button := Button.new()
	button.text = "ACCEPT"
	button.add_theme_color_override("font_color", TEXT_COLOR)
	button.add_theme_font_size_override("font_size", 22)
	row.add_child(button)
	
	button.connect("pressed", self, "_on_test_tone_pressed")
	
	return row

func _save_setting(key: String, value: float) -> void:
	var config = ConfigFile.new()
	config.load(user://settings.cfg)
	config.set_value("tablet_settings", key, value)
	config.save(user://settings.cfg)
	
	if settings_store != null:
		settings_store.apply_key(get_tree(), key, value)

func _on_mouse_entered() -> void:
	selected_row = get_index_in_parent()
	refresh()

func _on_mouse_exited() -> void:
	selected_row = -1
	refresh()

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var x_percent = (event.position.x / rect_size.x) * 100.0
		rows[selected_row].db = lerp(-40.0, 6.0, x_percent / 100.0)
		rows[selected_row].update_value()
		emit_signal("setting_changed", rows[selected_row].percent_label.text.to_lower().replace("%", ""), rows[selected_row].db)
		_save_setting(rows[selected_row].percent_label.text.to_lower().replace("%", ""), rows[selected_row].db)

func _on_test_tone_pressed() -> void:
	if DisplayServer.get_name() != "headless":
		var stream_gen := AudioStreamGenerator.new()
		var track := AudioStreamGeneratorTrack.new()
		stream_gen.add_track(track)
		
		var envelope := AudioEffectCompressor.new()
		envelope.ratio = 20.0
		envelope.attack_us = 500
		envelope.release_ms = 500
		
		var bus = AudioServer.create_bus("TestToneBus")
		AudioServer.audio_bus_add_effect(bus, envelope)
		
		var player := AudioStreamPlayer.new()
		player.stream = stream_gen
		player.bus = "TestToneBus"
		add_child(player)
		
		var wave = AudioStreamGeneratorWaveData.new()
		wave.set_format(AudioStreamGeneratorFormat.SIGNED_16, 44100, 1)
		
		for i in range(44100):
			var t = i / 44100.0
			var sample = sin(t * 2.0 * PI * 440.0) * 32767
			wave.set_sample_data(i, [sample])
		
		track.set_wave_data(wave)
		
		player.play()
		get_tree().create_timer(0.25).timeout.connect(func(): player.queue_free())
