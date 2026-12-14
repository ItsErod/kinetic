extends Control

## Constants for colors and font sizes
const BG_COLOR = Color(0.02, 0.04, 0.07)
const PANEL_COLOR = Color(0.06, 0.08, 0.11, 0.9)
const TEXT_COLOR = Color(0.92, 0.94, 0.96)
const MUTED_COLOR = Color(0.55, 0.6, 0.66)
const RED_COLOR = Color(1.0, 0.25, 0.2)
const BLUE_COLOR = Color(0.25, 0.55, 1.0)
const CYAN_COLOR = Color(0.3, 0.9, 1.0)
const AMBER_COLOR = Color(1.0, 0.75, 0.2)

const TITLE_FONT_SIZE = 40
const HEADING_FONT_SIZE = 28
const BODY_FONT_SIZE = 22
const SMALL_FONT_SIZE = 18

## Settings keys and default values
const DEFAULT_SETTINGS = {
	"window_mode": 0,
	"vsync": true,
	"fps_cap": 144,
	"fov": 95.0,
	"render_scale": 100,
	"quality": 2
}

signal setting_changed(key: String, value: Variant)

var page_title: String = ""
var settings_store: RefCounted = null

## UI elements
var options_container: VBoxContainer
var selected_index: int = 0

## Available options for each setting
var window_modes = ["Windowed", "Borderless", "Fullscreen"]
var vsync_options = ["On", "Off"]
var fps_caps = [60, 120, 144, 240, 0]
var fovs = range(70, 110, 5)
var render_scales = range(50, 101, 10)
var qualities = ["Low", "Medium", "High", "Ultra"]

## ConfigFile for saving settings
var config_file: ConfigFile = ConfigFile.new()

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	page_title = "GRAPHICS"
	
	if ResourceLoader.exists("res://scripts/tablet/settings_store.gd"):
		settings_store = load("res://scripts/tablet/settings_store.gd").new()
	
	config_file.load("user://settings.cfg")
	for key in DEFAULT_SETTINGS.keys():
		if not config_file.has_section_key("tablet_settings", key):
			config_file.set_value("tablet_settings", key, DEFAULT_SETTINGS[key])
	
	load_settings()
	create_ui()
	refresh()
	
	emit_signal("setting_changed", "window_mode", get_setting("window_mode"))
	emit_signal("setting_changed", "vsync", get_setting("vsync"))
	emit_signal("setting_changed", "fps_cap", get_setting("fps_cap"))
	emit_signal("setting_changed", "fov", get_setting("fov"))
	emit_signal("setting_changed", "render_scale", get_setting("render_scale"))
	emit_signal("setting_changed", "quality", get_setting("quality"))

func create_ui() -> void:
	options_container = VBoxContainer.new()
	add_child(options_container)
	
	var options = [
		"WINDOW MODE",
		"VSYNC",
		"FRAME CAP",
		"FIELD OF VIEW",
		"RENDER SCALE",
		"QUALITY"
	]
	
	for option in options:
		var hbox := HBoxContainer.new()
		hbox.add_theme_color_override("font_color", TEXT_COLOR)
		
		var label := Label.new()
		label.text = option
		label.add_theme_font_size_override("font_size", BODY_FONT_SIZE)
		hbox.add_child(label)
		
		var value_label := Label.new()
		value_label.text = ""
		value_label.add_theme_font_size_override("font_size", BODY_FONT_SIZE)
		value_label.add_theme_color_override("font_color", CYAN_COLOR)
		hbox.add_child(value_label)
		
		options_container.add_child(hbox)
	
	set_process(true)

func refresh() -> void:
	for i in range(options_container.get_child_count()):
		var hbox := options_container.get_child(i) as HBoxContainer
		var value_label := hbox.get_child(1) as Label
		
		if i == selected_index:
			hbox.add_theme_color_override("panel_modulate", PANEL_COLOR.lightened(0.2))
			hbox.add_theme_constant_override("separation", 4)
		else:
			hbox.add_theme_color_override("panel_modulate", PANEL_COLOR)
			hbox.add_theme_constant_override("separation", 2)
		
		match i:
			0: value_label.text = window_modes[get_setting("window_mode")]
			1: value_label.text = vsync_options[0 if get_setting("vsync") else 1]
			2: value_label.text = str(get_setting("fps_cap"))
			3: value_label.text = str(get_setting("fov"))
			4: value_label.text = str(get_setting("render_scale")) + "%"
			5: value_label.text = qualities[get_setting("quality")]

func handle_action(action: String) -> bool:
	match action:
		"up":
			selected_index -= 1
			if selected_index < 0:
				selected_index = options_container.get_child_count() - 1
			refresh()
			return true
		"down":
			selected_index += 1
			if selected_index >= options_container.get_child_count():
				selected_index = 0
			refresh()
			return true
		"left":
			change_value(-1)
			return true
		"right":
			change_value(1)
			return true
		"accept":
			cycle_option()
			return true
		"back":
			return false
	return false

func change_value(delta: int) -> void:
	var key: String
	var value: Variant
	
	match selected_index:
		0:
			key = "window_mode"
			value = (get_setting(key) + delta) % window_modes.size()
		1:
			key = "vsync"
			value = not get_setting(key)
		2:
			key = "fps_cap"
			value = fps_caps[(fps_caps.find(get_setting(key)) + delta) % fps_caps.size()]
		3:
			key = "fov"
			value = clamp(get_setting(key) + delta * 5, 70, 110)
		4:
			key = "render_scale"
			value = clamp(get_setting(key) + delta * 10, 50, 100)
		5:
			key = "quality"
			value = (get_setting(key) + delta) % qualities.size()
	
	set_setting(key, value)
	save_settings()
	if settings_store != null:
		settings_store.apply_key(get_tree(), key, value)
	emit_signal("setting_changed", key, value)

func cycle_option() -> void:
	var key: String
	var options: Array
	
	match selected_index:
		0:
			key = "window_mode"
			options = window_modes
		1:
			key = "vsync"
			options = vsync_options
		2:
			key = "fps_cap"
			options = fps_caps
		3:
			key = "fov"
			options = fovs
		4:
			key = "render_scale"
			options = render_scales
		5:
			key = "quality"
			options = qualities
	
	var current_value = get_setting(key)
	var new_value = options[(options.find(current_value) + 1) % options.size()]
	set_setting(key, new_value)
	save_settings()
	if settings_store != null:
		settings_store.apply_key(get_tree(), key, new_value)
	emit_signal("setting_changed", key, new_value)

func load_settings() -> void:
	for key in DEFAULT_SETTINGS.keys():
		config_file.set_value("tablet_settings", key, config_file.get_value("tablet_settings", key))

func save_settings() -> void:
	config_file.save("user://settings.cfg")

func get_setting(key: String) -> Variant:
	return config_file.get_value("tablet_settings", key)

func set_setting(key: String, value: Variant) -> void:
	config_file.set_value("tablet_settings", key, value)

func self_test() -> bool:
	set_setting("window_mode", 1)
	save_settings()
	return get_setting("window_mode") == 1
