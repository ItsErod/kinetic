extends Control

@signal closed()

const SETTINGS_FILE = "user://settings.cfg"
const SECTION = "settings"

@onready var settings_file := ConfigFile.new()
@onready var panel := Panel.new()
@onready var label_mouse_sensitivity := Label.new()
@onready var slider_mouse_sensitivity := HSlider.new()
@onready var label_fov := Label.new()
@onready var slider_fov := HSlider.new()
@onready var label_master_volume := Label.new()
@onready var slider_master_volume := HSlider.new()
@onready var label_music_volume := Label.new()
@onready var slider_music_volume := HSlider.new()
@onready var label_sfx_volume := Label.new()
@onready var slider_sfx_volume := HSlider.new()
@onready var check_fullscreen := CheckButton.new()
@onready var check_vsync := CheckButton.new()
@onready var check_psx_look := CheckButton.new()
@onready var button_apply_close := Button.new()
@onready var button_reset_defaults := Button.new()

func _ready() -> void:
	add_to_group("settings_menu")
	set_process_input(true)
	
	# Load settings
	settings_file.load(SETTINGS_FILE)
	
	# Create and configure the panel
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	panel.size_flags_vertical = SIZE_EXPAND_FILL
	panel.color = Color(0.06, 0.07, 0.09, 0.85)
	add_child(panel)
	
	# Mouse Sensitivity
	label_mouse_sensitivity.text = "Mouse Sensitivity: "
	slider_mouse_sensitivity.min_value = 0.1
	slider_mouse_sensitivity.max_value = 5.0
	slider_mouse_sensitivity.step = 0.1
	slider_mouse_sensitivity.value = load_value("mouse_sensitivity", 1.0)
	slider_mouse_sensitivity.connect("value_changed", self, "_on_slider_mouse_sensitivity_value_changed")
	panel.add_child(label_mouse_sensitivity)
	panel.add_child(slider_mouse_sensitivity)
	
	# FOV
	label_fov.text = "FOV: "
	slider_fov.min_value = 70
	slider_fov.max_value = 110
	slider_fov.step = 1
	slider_fov.value = load_value("fov", 90)
	slider_fov.connect("value_changed", self, "_on_slider_fov_value_changed")
	panel.add_child(label_fov)
	panel.add_child(slider_fov)
	
	# Master Volume
	label_master_volume.text = "Master Volume: "
	slider_master_volume.min_value = 0
	slider_master_volume.max_value = 1
	slider_master_volume.step = 0.01
	slider_master_volume.value = load_value("master_volume", 1.0)
	slider_master_volume.connect("value_changed", self, "_on_slider_master_volume_value_changed")
	panel.add_child(label_master_volume)
	panel.add_child(slider_master_volume)
	
	# Music Volume
	label_music_volume.text = "Music Volume: "
	slider_music_volume.min_value = 0
	slider_music_volume.max_value = 1
	slider_music_volume.step = 0.01
	slider_music_volume.value = load_value("music_volume", 0.8)
	slider_music_volume.connect("value_changed", self, "_on_slider_music_volume_value_changed")
	panel.add_child(label_music_volume)
	panel.add_child(slider_music_volume)
	
	# SFX Volume
	label_sfx_volume.text = "SFX Volume: "
	slider_sfx_volume.min_value = 0
	slider_sfx_volume.max_value = 1
	slider_sfx_volume.step = 0.01
	slider_sfx_volume.value = load_value("sfx_volume", 1.0)
	slider_sfx_volume.connect("value_changed", self, "_on_slider_sfx_volume_value_changed")
	panel.add_child(label_sfx_volume)
	panel.add_child(slider_sfx_volume)
	
	# Fullscreen
	check_fullscreen.text = "Fullscreen"
	check_fullscreen.pressed = load_value("fullscreen", false)
	check_fullscreen.connect("pressed_changed", self, "_on_check_fullscreen_pressed_changed")
	panel.add_child(check_fullscreen)
	
	# VSync
	check_vsync.text = "VSync"
	check_vsync.pressed = load_value("vsync", false)
	check_vsync.connect("pressed_changed", self, "_on_check_vsync_pressed_changed")
	panel.add_child(check_vsync)
	
	# PSX Look
	check_psx_look.text = "PSX Look"
	check_psx_look.pressed = load_value("psx_look", true)
	check_psx_look.connect("pressed_changed", self, "_on_check_psx_look_pressed_changed")
	panel.add_child(check_psx_look)
	
	# Buttons
	button_apply_close.text = "Apply and Close"
	button_apply_close.connect("pressed", self, "_on_button_apply_close_pressed")
	panel.add_child(button_apply_close)
	
	button_reset_defaults.text = "Reset to Defaults"
	button_reset_defaults.connect("pressed", self, "_on_button_reset_defaults_pressed")
	panel.add_child(button_reset_defaults)

func _process(delta: float) -> void:
	var size := get_viewport_rect().size
	set_position(Vector2i(size.width / 2 - 260, size.height / 2 - 230))
	set_size(Size2i(520, 460))

func _on_slider_mouse_sensitivity_value_changed(value: float) -> void:
	label_mouse_sensitivity.text = "Mouse Sensitivity: " + str(value)
	var player := get_tree().get_first_node_in_group("player")
	if player != null and "mouse_sensitivity" in player:
		player.mouse_sensitivity = value
	
	var psx_post := get_tree().get_first_node_in_group("psx_post")
	if psx_post != null and psx_post.has_method("set_enabled"):
		psx_post.set_enabled(value > 1.0)
	
	settings_file[SECTION]["mouse_sensitivity"] = value

func _on_slider_fov_value_changed(value: int) -> void:
	label_fov.text = "FOV: " + str(value)
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		camera.projection_degrees = value
	settings_file[SECTION]["fov"] = value

func _on_slider_master_volume_value_changed(value: float) -> void:
	label_master_volume.text = "Master Volume: " + str(value)
	var bus_index := AudioServer.get_bus_index("Master")
	if bus_index >= 0:
		AudioServer.set_bus_volume_db(bus_index, linear_to_db(value))
	settings_file[SECTION]["master_volume"] = value

func _on_slider_music_volume_value_changed(value: float) -> void:
	label_music_volume.text = "Music Volume: " + str(value)
	var bus_index := AudioServer.get_bus_index("Music")
	if bus_index >= 0:
		AudioServer.set_bus_volume_db(bus_index, linear_to_db(value))
	settings_file[SECTION]["music_volume"] = value

func _on_slider_sfx_volume_value_changed(value: float) -> void:
	label_sfx_volume.text = "SFX Volume: " + str(value)
	var bus_index := AudioServer.get_bus_index("SFX")
	if bus_index >= 0:
		AudioServer.set_bus_volume_db(bus_index, linear_to_db(value))
	settings_file[SECTION]["sfx_volume"] = value

func _on_check_fullscreen_pressed_changed(pressed: bool) -> void:
	check_fullscreen.text = pressed ? "Fullscreen (On)" : "Fullscreen (Off)"
	DisplayServer.window_set_mode(pressed ? DisplayServer.WINDOW_MODE_FULLSCREEN : DisplayServer.WINDOW_MODE_WINDOWED)
	settings_file[SECTION]["fullscreen"] = pressed

func _on_check_vsync_pressed_changed(pressed: bool) -> void:
	check_vsync.text = pressed ? "VSync (On)" : "VSync (Off)"
	DisplayServer.window_set_vsync_mode(pressed ? DisplayServer.VSYNC_ENABLED : DisplayServer.VSYNC_DISABLED)
	settings_file[SECTION]["vsync"] = pressed

func _on_check_psx_look_pressed_changed(pressed: bool) -> void:
	check_psx_look.text = pressed ? "PSX Look (On)" : "PSX Look (Off)"
	var player := get_tree().get_first_node_in_group("player")
	if player != null and "psx_look" in player:
		player.psx_look = pressed
	settings_file[SECTION]["psx_look"] = pressed

func _on_button_apply_close_pressed() -> void:
	emit_signal("closed")
	queue_free()

func _on_button_reset_defaults_pressed() -> void:
	slider_mouse_sensitivity.value = 1.0
	slider_fov.value = 90
	slider_master_volume.value = 1.0
	slider_music_volume.value = 0.8
	slider_sfx_volume.value = 1.0
	check_fullscreen.pressed = false
	check_vsync.pressed = false
	check_psx_look.pressed = true
	
	settings_file.erase_section(SECTION)
	
	# Reapply settings to update the UI and apply changes
	_on_slider_mouse_sensitivity_value_changed(1.0)
	_on_slider_fov_value_changed(90)
	_on_slider_master_volume_value_changed(1.0)
	_on_slider_music_volume_value_changed(0.8)
	_on_slider_sfx_volume_value_changed(1.0)
	_on_check_fullscreen_pressed_changed(false)
	_on_check_vsync_pressed_changed(false)
	_on_check_psx_look_pressed_changed(true)

static func load_value(key: String, default_value) -> Variant:
	var value := default_value
	if settings_file.has_section_key(SECTION, key):
		value = settings_file.get_value(SECTION, key)
	return value
