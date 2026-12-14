extends Control

signal closed

const SETTINGS_FILE = "user://settings.cfg"
const SECTION = "settings"

var settings_file := ConfigFile.new()
var panel := Panel.new()
var label_mouse_sensitivity := Label.new()
var slider_mouse_sensitivity := HSlider.new()
var label_fov := Label.new()
var slider_fov := HSlider.new()
var label_master_volume := Label.new()
var slider_master_volume := HSlider.new()
var label_music_volume := Label.new()
var slider_music_volume := HSlider.new()
var label_sfx_volume := Label.new()
var slider_sfx_volume := HSlider.new()
var check_fullscreen := CheckButton.new()
var check_vsync := CheckButton.new()
var check_psx_look := CheckButton.new()
var button_apply_close := Button.new()
var button_reset_defaults := Button.new()

func _ready() -> void:
	add_to_group("settings_menu")
	set_process_input(true)
	
	# Load settings
	settings_file.load(SETTINGS_FILE)
	
	# Create and configure the panel
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	panel.size_flags_vertical = SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.09, 0.85)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)
	
	# Mouse Sensitivity
	label_mouse_sensitivity.text = "Mouse Sensitivity: "
	slider_mouse_sensitivity.min_value = 0.1
	slider_mouse_sensitivity.max_value = 5.0
	slider_mouse_sensitivity.step = 0.1
	slider_mouse_sensitivity.value = load_value("mouse_sensitivity", 1.0)
	slider_mouse_sensitivity.value_changed.connect(_on_slider_mouse_sensitivity_value_changed)
	panel.add_child(label_mouse_sensitivity)
	panel.add_child(slider_mouse_sensitivity)
	
	# FOV
	label_fov.text = "FOV: "
	slider_fov.min_value = 70
	slider_fov.max_value = 110
	slider_fov.step = 1
	slider_fov.value = load_value("fov", 90)
	slider_fov.value_changed.connect(_on_slider_fov_value_changed)
	panel.add_child(label_fov)
	panel.add_child(slider_fov)
	
	# Master Volume
	label_master_volume.text = "Master Volume: "
	slider_master_volume.min_value = 0
	slider_master_volume.max_value = 1
	slider_master_volume.step = 0.01
	slider_master_volume.value = load_value("master_volume", 1.0)
	slider_master_volume.value_changed.connect(_on_slider_master_volume_value_changed)
	panel.add_child(label_master_volume)
	panel.add_child(slider_master_volume)
	
	# Music Volume
	label_music_volume.text = "Music Volume: "
	slider_music_volume.min_value = 0
	slider_music_volume.max_value = 1
	slider_music_volume.step = 0.01
	slider_music_volume.value = load_value("music_volume", 0.8)
	slider_music_volume.value_changed.connect(_on_slider_music_volume_value_changed)
	panel.add_child(label_music_volume)
	panel.add_child(slider_music_volume)
	
	# SFX Volume
	label_sfx_volume.text = "SFX Volume: "
	slider_sfx_volume.min_value = 0
	slider_sfx_volume.max_value = 1
	slider_sfx_volume.step = 0.01
	slider_sfx_volume.value = load_value("sfx_volume", 1.0)
	slider_sfx_volume.value_changed.connect(_on_slider_sfx_volume_value_changed)
	panel.add_child(label_sfx_volume)
	panel.add_child(slider_sfx_volume)
	
	# Fullscreen
	check_fullscreen.text = "Fullscreen"
	check_fullscreen.button_pressed = load_value("fullscreen", false)
	check_fullscreen.toggled.connect(_on_check_fullscreen_pressed_changed)
	panel.add_child(check_fullscreen)
	
	# VSync
	check_vsync.text = "VSync"
	check_vsync.button_pressed = load_value("vsync", false)
	check_vsync.toggled.connect(_on_check_vsync_pressed_changed)
	panel.add_child(check_vsync)
	
	# PSX Look
	check_psx_look.text = "PSX Look"
	check_psx_look.button_pressed = load_value("psx_look", true)
	check_psx_look.toggled.connect(_on_check_psx_look_pressed_changed)
	panel.add_child(check_psx_look)
	
	# Buttons
	button_apply_close.text = "Apply and Close"
	button_apply_close.pressed.connect(_on_button_apply_close_pressed)
	panel.add_child(button_apply_close)
	
	button_reset_defaults.text = "Reset to Defaults"
	button_reset_defaults.pressed.connect(_on_button_reset_defaults_pressed)
	panel.add_child(button_reset_defaults)

func _process(_delta: float) -> void:
	var vp_size: Vector2 = get_viewport_rect().size
	set_position(Vector2(vp_size.x / 2 - 260, vp_size.y / 2 - 230))
	set_size(Vector2(520, 460))

func _on_slider_mouse_sensitivity_value_changed(value: float) -> void:
	label_mouse_sensitivity.text = "Mouse Sensitivity: " + str(value)
	var player = get_tree().get_first_node_in_group("player")
	if player != null and "mouse_sensitivity" in player:
		player.mouse_sensitivity = value
	
	var psx_post = get_tree().get_first_node_in_group("psx_post")
	if psx_post != null and psx_post.has_method("set_enabled"):
		psx_post.set_enabled(value > 1.0)
	
	settings_file.set_value(SECTION, "mouse_sensitivity", value)

func _on_slider_fov_value_changed(value: float) -> void:
	label_fov.text = "FOV: " + str(value)
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		camera.fov = value
	settings_file.set_value(SECTION, "fov", value)

func _on_slider_master_volume_value_changed(value: float) -> void:
	label_master_volume.text = "Master Volume: " + str(value)
	var bus_index: int = AudioServer.get_bus_index("Master")
	if bus_index >= 0:
		AudioServer.set_bus_volume_db(bus_index, linear_to_db(value))
	settings_file.set_value(SECTION, "master_volume", value)

func _on_slider_music_volume_value_changed(value: float) -> void:
	label_music_volume.text = "Music Volume: " + str(value)
	var bus_index: int = AudioServer.get_bus_index("Music")
	if bus_index >= 0:
		AudioServer.set_bus_volume_db(bus_index, linear_to_db(value))
	settings_file.set_value(SECTION, "music_volume", value)

func _on_slider_sfx_volume_value_changed(value: float) -> void:
	label_sfx_volume.text = "SFX Volume: " + str(value)
	var bus_index: int = AudioServer.get_bus_index("SFX")
	if bus_index >= 0:
		AudioServer.set_bus_volume_db(bus_index, linear_to_db(value))
	settings_file.set_value(SECTION, "sfx_volume", value)

func _on_check_fullscreen_pressed_changed(pressed: bool) -> void:
	check_fullscreen.text = ("Fullscreen (On)" if pressed else "Fullscreen (Off)")
	DisplayServer.window_set_mode((DisplayServer.WINDOW_MODE_FULLSCREEN if pressed else DisplayServer.WINDOW_MODE_WINDOWED))
	settings_file.set_value(SECTION, "fullscreen", pressed)

func _on_check_vsync_pressed_changed(pressed: bool) -> void:
	check_vsync.text = ("VSync (On)" if pressed else "VSync (Off)")
	DisplayServer.window_set_vsync_mode((DisplayServer.VSYNC_ENABLED if pressed else DisplayServer.VSYNC_DISABLED))
	settings_file.set_value(SECTION, "vsync", pressed)

func _on_check_psx_look_pressed_changed(pressed: bool) -> void:
	check_psx_look.text = ("PSX Look (On)" if pressed else "PSX Look (Off)")
	var player = get_tree().get_first_node_in_group("player")
	if player != null and "psx_look" in player:
		player.psx_look = pressed
	settings_file.set_value(SECTION, "psx_look", pressed)

func _on_button_apply_close_pressed() -> void:
	emit_signal("closed")
	queue_free()

func _on_button_reset_defaults_pressed() -> void:
	slider_mouse_sensitivity.value = 1.0
	slider_fov.value = 90
	slider_master_volume.value = 1.0
	slider_music_volume.value = 0.8
	slider_sfx_volume.value = 1.0
	check_fullscreen.button_pressed = false
	check_vsync.button_pressed = false
	check_psx_look.button_pressed = true
	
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

func load_value(key: String, default_value: Variant) -> Variant:
	var value: Variant = default_value
	if settings_file.has_section_key(SECTION, key):
		value = settings_file.get_value(SECTION, key)
	return value
