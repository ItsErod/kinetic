extends CanvasLayer
## Pause and settings menu. Esc (ui_cancel) opens and closes it.
## Settings persist to user://settings.cfg and are applied on _ready.

const Tuning = preload("res://scripts/tuning.gd")
const QuietMode = preload("res://scripts/debug/quiet_mode.gd")

const SETTINGS_PATH := "user://settings.cfg"
const SECTION := "settings"

const PANEL_COLOR := Color(0.05, 0.06, 0.08, 0.94)
const TEXT_COLOR := Color(0.92, 0.9, 0.86)
const DIM_COLOR := Color(0.6, 0.62, 0.66)
const RED := Color(1.0, 0.25, 0.2)
const BLUE := Color(0.25, 0.55, 1.0)

const SENS_MIN_MULT := 0.25
const SENS_MAX_MULT := 3.0
const FOV_MIN := 75.0
const FOV_MAX := 115.0
const VOL_MIN_DB := -40.0
const VOL_MAX_DB := 6.0

var is_open := false

var mouse_sensitivity: float = Tuning.MOUSE_SENSITIVITY
var fov := 95.0
var master_volume_db := 0.0
var psx := true

var _root: Control = null
var _sens_slider: HSlider = null
var _sens_label: Label = null
var _fov_slider: HSlider = null
var _fov_label: Label = null
var _vol_slider: HSlider = null
var _vol_label: Label = null
var _psx_check: CheckBox = null
var _resume_button: Button = null


func _ready() -> void:
	add_to_group("pause_menu")
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 90
	_read_current_defaults()
	_load_settings()
	_build_ui()
	_sync_widgets()
	_root.visible = false
	# Other parts may still be finishing their own _ready, so apply next frame too.
	_apply_all()
	call_deferred("_apply_all")


func _read_current_defaults() -> void:
	var cam := _get_camera()
	if cam != null:
		fov = cam.fov
	var post := _get_psx_post()
	if post != null and "enabled" in post:
		psx = bool(post.enabled)
	if AudioServer.bus_count > 0:
		master_volume_db = AudioServer.get_bus_volume_db(0)


# ---------------------------------------------------------------- open / close

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		set_open(not is_open)
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func set_open(on: bool) -> void:
	is_open = on
	if _root != null:
		_root.visible = on
	var tree := get_tree()
	if tree != null:
		tree.paused = on
	if on:
		QuietMode.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		if _resume_button != null and not QuietMode.is_quiet():
			_resume_button.grab_focus()
	else:
		QuietMode.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		_save_settings()


func open() -> void:
	set_open(true)


func close() -> void:
	set_open(false)


# ---------------------------------------------------------------- apply

func _apply_all() -> void:
	_apply_sensitivity()
	_apply_fov()
	_apply_volume()
	_apply_psx()


func _apply_sensitivity() -> void:
	for p in get_tree().get_nodes_in_group("player"):
		if p != null and "mouse_sensitivity" in p:
			p.mouse_sensitivity = mouse_sensitivity


func _apply_fov() -> void:
	var cam := _get_camera()
	if cam != null:
		cam.fov = fov


func _apply_volume() -> void:
	if AudioServer.bus_count > 0:
		AudioServer.set_bus_volume_db(0, master_volume_db)
		AudioServer.set_bus_mute(0, master_volume_db <= VOL_MIN_DB + 0.01)


func _apply_psx() -> void:
	var post := _get_psx_post()
	if post == null or not post.has_method("set_enabled"):
		return
	if "enabled" in post and bool(post.enabled) == psx:
		return
	post.set_enabled(psx)


func _get_camera() -> Camera3D:
	var tree := get_tree()
	if tree == null:
		return null
	for c in tree.get_nodes_in_group("player_camera"):
		if c is Camera3D:
			return c as Camera3D
	return null


func _get_psx_post() -> Node:
	var tree := get_tree()
	if tree == null:
		return null
	var nodes := tree.get_nodes_in_group("psx_post")
	if nodes.size() > 0:
		return nodes[0]
	return null


# ---------------------------------------------------------------- persistence

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	var base: float = Tuning.MOUSE_SENSITIVITY
	mouse_sensitivity = clampf(float(cfg.get_value(SECTION, "mouse_sensitivity", mouse_sensitivity)), base * SENS_MIN_MULT, base * SENS_MAX_MULT)
	fov = clampf(float(cfg.get_value(SECTION, "fov", fov)), FOV_MIN, FOV_MAX)
	master_volume_db = clampf(float(cfg.get_value(SECTION, "master_volume_db", master_volume_db)), VOL_MIN_DB, VOL_MAX_DB)
	psx = bool(cfg.get_value(SECTION, "psx", psx))


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value(SECTION, "fov", fov)
	cfg.set_value(SECTION, "master_volume_db", master_volume_db)
	cfg.set_value(SECTION, "psx", psx)
	var err := cfg.save(SETTINGS_PATH)
	if err != OK:
		push_warning("KINETIC: could not save settings (" + str(err) + ")")


# ---------------------------------------------------------------- callbacks

func _on_resume() -> void:
	set_open(false)


func _on_quit() -> void:
	_save_settings()
	get_tree().quit()


func _on_sens_changed(v: float) -> void:
	mouse_sensitivity = Tuning.MOUSE_SENSITIVITY * v
	_apply_sensitivity()
	_update_labels()


func _on_fov_changed(v: float) -> void:
	fov = v
	_apply_fov()
	_update_labels()


func _on_vol_changed(v: float) -> void:
	master_volume_db = v
	_apply_volume()
	_update_labels()


func _on_psx_toggled(on: bool) -> void:
	psx = on
	_apply_psx()


func _sync_widgets() -> void:
	var base: float = Tuning.MOUSE_SENSITIVITY
	if _sens_slider != null:
		_sens_slider.set_value_no_signal(mouse_sensitivity / base if base > 0.0 else 1.0)
	if _fov_slider != null:
		_fov_slider.set_value_no_signal(fov)
	if _vol_slider != null:
		_vol_slider.set_value_no_signal(master_volume_db)
	if _psx_check != null:
		_psx_check.set_pressed_no_signal(psx)
	_update_labels()


func _update_labels() -> void:
	var base: float = Tuning.MOUSE_SENSITIVITY
	if _sens_label != null:
		var mult := mouse_sensitivity / base if base > 0.0 else 1.0
		_sens_label.text = "%.2fx" % mult
	if _fov_label != null:
		_fov_label.text = "%d" % int(round(fov))
	if _vol_label != null:
		if master_volume_db <= VOL_MIN_DB + 0.01:
			_vol_label.text = "MUTE"
		else:
			_vol_label.text = "%+.0f dB" % master_volume_db


# ---------------------------------------------------------------- UI build

func _build_ui() -> void:
	_root = Control.new()
	_root.name = "PauseRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.0, 0.02, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(420, 0)
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL_COLOR
	sb.border_color = Color(0.2, 0.22, 0.26, 1.0)
	sb.set_border_width_all(2)
	sb.border_width_left = 4
	sb.border_width_right = 4
	sb.set_corner_radius_all(0)
	sb.anti_aliasing = false
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 16
	sb.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	# Title with red / blue accent stripe
	var title := _make_label("PAUSED", 28, TEXT_COLOR)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var stripe := HBoxContainer.new()
	stripe.add_theme_constant_override("separation", 0)
	stripe.custom_minimum_size = Vector2(0, 4)
	var r := ColorRect.new()
	r.color = RED
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.custom_minimum_size = Vector2(0, 4)
	stripe.add_child(r)
	var b := ColorRect.new()
	b.color = BLUE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 4)
	stripe.add_child(b)
	vb.add_child(stripe)

	_resume_button = _make_button("RESUME", BLUE)
	_resume_button.pressed.connect(_on_resume)
	vb.add_child(_resume_button)

	vb.add_child(_make_label("SETTINGS", 14, DIM_COLOR))

	var sens_row := _make_slider_row("MOUSE SENS", SENS_MIN_MULT, SENS_MAX_MULT, 0.05)
	vb.add_child(sens_row[0])
	_sens_slider = sens_row[1]
	_sens_label = sens_row[2]
	_sens_slider.value_changed.connect(_on_sens_changed)

	var fov_row := _make_slider_row("FOV", FOV_MIN, FOV_MAX, 1.0)
	vb.add_child(fov_row[0])
	_fov_slider = fov_row[1]
	_fov_label = fov_row[2]
	_fov_slider.value_changed.connect(_on_fov_changed)

	var vol_row := _make_slider_row("MASTER VOL", VOL_MIN_DB, VOL_MAX_DB, 1.0)
	vb.add_child(vol_row[0])
	_vol_slider = vol_row[1]
	_vol_label = vol_row[2]
	_vol_slider.value_changed.connect(_on_vol_changed)

	_psx_check = CheckBox.new()
	_psx_check.text = "PSX LOOK"
	_psx_check.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_psx_check.add_theme_font_size_override("font_size", 16)
	_psx_check.add_theme_color_override("font_color", TEXT_COLOR)
	_psx_check.add_theme_color_override("font_pressed_color", TEXT_COLOR)
	_psx_check.add_theme_color_override("font_hover_color", BLUE)
	_psx_check.toggled.connect(_on_psx_toggled)
	vb.add_child(_psx_check)

	var quit := _make_button("QUIT", RED)
	quit.pressed.connect(_on_quit)
	vb.add_child(quit)

	var hint := _make_label("ESC TO RESUME", 12, DIM_COLOR)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hint)


func _make_label(text: String, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l


func _make_button(text: String, accent: Color) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, 36)
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.add_theme_font_size_override("font_size", 18)
	btn.add_theme_color_override("font_color", TEXT_COLOR)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_color_override("font_focus_color", Color.WHITE)
	btn.add_theme_stylebox_override("normal", _flat_box(Color(0.1, 0.11, 0.14, 1.0), accent.darkened(0.4)))
	btn.add_theme_stylebox_override("hover", _flat_box(accent.darkened(0.55), accent))
	btn.add_theme_stylebox_override("pressed", _flat_box(accent.darkened(0.3), accent))
	btn.add_theme_stylebox_override("focus", _flat_box(Color(0, 0, 0, 0), accent))
	return btn


func _flat_box(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.border_width_left = 4
	sb.set_corner_radius_all(0)
	sb.anti_aliasing = false
	return sb


## Returns [row: HBoxContainer, slider: HSlider, value_label: Label].
func _make_slider_row(title: String, min_v: float, max_v: float, step_v: float) -> Array:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)

	var name_label := _make_label(title, 16, TEXT_COLOR)
	name_label.custom_minimum_size = Vector2(130, 0)
	row.add_child(name_label)

	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step_v
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(160, 20)
	slider.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.14, 0.15, 0.18, 1.0)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	track.anti_aliasing = false
	slider.add_theme_stylebox_override("slider", track)
	var fill := StyleBoxFlat.new()
	fill.bg_color = RED
	fill.content_margin_top = 3
	fill.content_margin_bottom = 3
	fill.anti_aliasing = false
	slider.add_theme_stylebox_override("grabber_area", fill)
	var fill_hl := StyleBoxFlat.new()
	fill_hl.bg_color = BLUE
	fill_hl.content_margin_top = 3
	fill_hl.content_margin_bottom = 3
	fill_hl.anti_aliasing = false
	slider.add_theme_stylebox_override("grabber_area_highlight", fill_hl)
	row.add_child(slider)

	var value_label := _make_label("", 16, BLUE)
	value_label.custom_minimum_size = Vector2(70, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value_label)

	return [row, slider, value_label]
