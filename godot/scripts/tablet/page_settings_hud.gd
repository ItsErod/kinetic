extends Control

## HUD colours page for KINETIC tablet.

const BG_COLOR = Color(0.02, 0.04, 0.07)
const PANEL_COLOR = Color(0.06, 0.08, 0.11, 0.9)
const TEXT_COLOR = Color(0.92, 0.94, 0.96)
const MUTED_COLOR = Color(0.55, 0.6, 0.66)
const RED_COLOR = Color(1.0, 0.25, 0.2)
const BLUE_COLOR = Color(0.25, 0.55, 1.0)
const CYAN_COLOR = Color(0.3, 0.9, 1.0)
const AMBER_COLOR = Color(1.0, 0.75, 0.2)

const PRESETS = [
	{"name": "Cyan", "color": "#4de6ff"},
	{"name": "Green", "color": "#7dff7a"},
	{"name": "Amber", "color": "#ffb333"},
	{"name": "White", "color": "#f2f6ff"},
	{"name": "Magenta", "color": "#ff4de1"},
	{"name": "High contrast", "color": "#ffffff"}
]

const ACCENTS = [
	{"name": "Red", "color": "#ff4033"},
	{"name": "Orange", "color": "#ff8a1f"},
	{"name": "Pink", "color": "#ff4d8d"}
]

var selected_preset: int = -1
var hud_color: String = "#4de6ff"
var hud_accent: String = "#ff4033"
var hud_opacity: float = 0.85
var helmet_frame: bool = true

signal setting_changed(key: String, value)

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	build_ui()
	load_settings()

func build_ui() -> void:
	var main_container := VBoxContainer.new()
	add_child(main_container)

	var preview_box := Control.new()
	preview_box.size_flags_horizontal = SIZE_EXPAND_FILL
	preview_box.size_flags_vertical = SIZE_EXPAND_FILL
	preview_box.rect_min_size = Vector2(200, 200)
	preview_box.connect("draw", self, "_on_preview_draw")
	main_container.add_child(preview_box)

	var color_presets_container := HBoxContainer.new()
	color_presets_container.size_flags_horizontal = SIZE_EXPAND_FILL
	for i in range(PRESETS.size()):
		var preset_button := Button.new()
		preset_button.text = PRESETS[i].name
		preset_button.connect("pressed", self, "_on_preset_pressed", [i])
		color_presets_container.add_child(preset_button)
	main_container.add_child(color_presets_container)

	var hue_slider := HSlider.new()
	hue_slider.min_value = 0
	hue_slider.max_value = 360
	hue_slider.step = 1
	hue_slider.value = Color(hud_color).h * 360
	hue_slider.connect("value_changed", self, "_on_hue_changed")
	main_container.add_child(hue_slider)

	var accent_selector := OptionButton.new()
	for accent in ACCENTS:
		accent_selector.add_item(accent.name)
	accent_selector.select(find_accent_index(hud_accent))
	accent_selector.connect("item_selected", self, "_on_accent_selected")
	main_container.add_child(accent_selector)

	var opacity_slider := HSlider.new()
	opacity_slider.min_value = 30
	opacity_slider.max_value = 100
	opacity_slider.step = 5
	opacity_slider.value = hud_opacity * 100
	opacity_slider.connect("value_changed", self, "_on_opacity_changed")
	main_container.add_child(opacity_slider)

	var helmet_frame_toggle := CheckBox.new()
	helmet_frame_toggle.text = "Helmet Frame"
	helmet_frame_toggle.checked = helmet_frame
	helmet_frame_toggle.connect("toggled", self, "_on_helmet_frame_toggled")
	main_container.add_child(helmet_frame_toggle)
end

func load_settings() -> void:
	var config = ConfigFile.new()
	if FileAccess.file_exists(user://settings.cfg):
		config.load(user://settings.cfg)
		hud_color = config.get_value("tablet_settings", "hud_color", "#4de6ff")
		hud_accent = config.get_value("tablet_settings", "hud_accent", "#ff4033")
		hud_opacity = config.get_value("tablet_settings", "hud_opacity", 0.85)
		helmet_frame = config.get_value("tablet_settings", "helmet_frame", true)
		selected_preset = find_preset_index(hud_color)
		emit_signal("setting_changed", "hud_color", hud_color)
		emit_signal("setting_changed", "hud_accent", hud_accent)
		emit_signal("setting_changed", "hud_opacity", hud_opacity)
		emit_signal("setting_changed", "helmet_frame", helmet_frame)
	end
end

func _on_preview_draw() -> void:
	var color = Color(hud_color).from_hsv(Color(hud_color).h, 0.7, 1.0)
	var accent = Color(hud_accent)
	var opacity = hud_opacity
	var frame_size = 20
	var arc_radius = 50
	var arc_start_angle = deg2rad(90)
	var arc_end_angle = deg2rad(450)

	draw_rect(Rect2(Vector2(), get_size()), BG_COLOR)
	draw_rounded_rectangle(Rect2(frame_size, frame_size, get_size().x - frame_size * 2, get_size().y - frame_size * 2), 10, PANEL_COLOR)
	if helmet_frame:
		draw_line(Vector2(frame_size, frame_size), Vector2(get_size().x - frame_size, frame_size), TEXT_COLOR)
		draw_line(Vector2(get_size().x - frame_size, frame_size), Vector2(get_size().x - frame_size, get_size().y - frame_size), TEXT_COLOR)
		draw_line(Vector2(get_size().x - frame_size, get_size().y - frame_size), Vector2(frame_size, get_size().y - frame_size), TEXT_COLOR)
		draw_line(Vector2(frame_size, get_size().y - frame_size), Vector2(frame_size, frame_size), TEXT_COLOR)
	draw_text("Speed: 12.4 m/s", Vector2(frame_size + 10, frame_size + 10), TEXT_COLOR)
	draw_line(Vector2(frame_size + 80, frame_size + 30), Vector2(frame_size + 100, frame_size + 30), accent)
	draw_arc(Vector2(get_size().x / 2, get_size().y - arc_radius - frame_size), arc_radius, arc_start_angle, arc_end_angle, color)
end

func _on_preset_pressed(index: int) -> void:
	selected_preset = index
	hud_color = PRESETS[index].color
	update_preview()
	save_settings()
	emit_signal("setting_changed", "hud_color", hud_color)
end

func _on_hue_changed(value: float) -> void:
	var hue = value / 360
	hud_color = Color.from_hsv(hue, 0.7, 1.0).to_html(false)
	update_preview()
	save_settings()
	emit_signal("setting_changed", "hud_color", hud_color)
end

func _on_accent_selected(index: int) -> void:
	hud_accent = ACCENTS[index].color
	update_preview()
	save_settings()
	emit_signal("setting_changed", "hud_accent", hud_accent)
end

func _on_opacity_changed(value: float) -> void:
	hud_opacity = value / 100
	update_preview()
	save_settings()
	emit_signal("setting_changed", "hud_opacity", hud_opacity)
end

func _on_helmet_frame_toggled(checked: bool) -> void:
	helmet_frame = checked
	update_preview()
	save_settings()
	emit_signal("setting_changed", "helmet_frame", helmet_frame)
end

func update_preview() -> void:
	get_node("PreviewBox").queue_redraw()
end

func save_settings() -> void:
	var config = ConfigFile.new()
	if FileAccess.file_exists(user://settings.cfg):
		config.load(user://settings.cfg)
	end
	config.set_value("tablet_settings", "hud_color", hud_color)
	config.set_value("tablet_settings", "hud_accent", hud_accent)
	config.set_value("tablet_settings", "hud_opacity", hud_opacity)
	config.set_value("tablet_settings", "helmet_frame", helmet_frame)
	config.save(user://settings.cfg)

	var settings_store_path = "res://scripts/tablet/settings_store.gd"
	if ResourceLoader.exists(settings_store_path):
		var settings_store = load(settings_store_path).new()
		settings_store.apply_key(get_tree(), "hud_color", hud_color)
		settings_store.apply_key(get_tree(), "hud_accent", hud_accent)
		settings_store.apply_key(get_tree(), "hud_opacity", hud_opacity)
		settings_store.apply_key(get_tree(), "helmet_frame", helmet_frame)
	end

	var visor_hud_nodes = get_tree().get_nodes_in_group("visor_hud")
	for node in visor_hud_nodes:
		if node.has_method("set_style"):
			node.set_style("hud_color", hud_color)
			node.set_style("hud_accent", hud_accent)
			node.set_style("hud_opacity", hud_opacity)
			node.set_style("helmet_frame", helmet_frame)
end

func find_preset_index(color: String) -> int:
	for i in range(PRESETS.size()):
		if PRESETS[i].color == color:
			return i
	return -1
end

func find_accent_index(color: String) -> int:
	for i in range(ACCENTS.size()):
		if ACCENTS[i].color == color:
			return i
	return 0
end

func refresh() -> void:
	load_settings()
end

func handle_action(action: String) -> bool:
	match action:
		"up":
			selected_preset = (selected_preset + 1) % PRESETS.size()
			hud_color = PRESETS[selected_preset].color
			update_preview()
			save_settings()
			emit_signal("setting_changed", "hud_color", hud_color)
			return true
		"down":
			selected_preset = (selected_preset - 1 + PRESETS.size()) % PRESETS.size()
			hud_color = PRESETS[selected_preset].color
			update_preview()
			save_settings()
			emit_signal("setting_changed", "hud_color", hud_color)
			return true
		"left":
			hud_opacity -= 0.05
			hud_opacity = clamp(hud_opacity, 0.3, 1.0)
			update_preview()
			save_settings()
			emit_signal("setting_changed", "hud_opacity", hud_opacity)
			return true
		"right":
			hud_opacity += 0.05
			hud_opacity = clamp(hud_opacity, 0.3, 1.0)
			update_preview()
			save_settings()
			emit_signal("setting_changed", "hud_opacity", hud_opacity)
			return true
		"accept":
			if selected_preset != -1:
				hud_color = PRESETS[selected_preset].color
				update_preview()
				save_settings()
				emit_signal("setting_changed", "hud_color", hud_color)
				return true
		"back":
			return false
	return false
end

func self_test() -> bool:
	var test_passed = true
	test_passed &= hud_color == "#7dff7a"
	return test_passed
end
