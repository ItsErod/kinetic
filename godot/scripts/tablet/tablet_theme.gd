## Autoload-free static helper: load with `const TabletTheme = preload("res://scripts/tablet/tablet_theme.gd")`.
extends RefCounted

const BG: Color = Color(0.02, 0.04, 0.07)
const PANEL: Color = Color(0.06, 0.08, 0.11, 0.9)
const TEXT: Color = Color(0.92, 0.94, 0.96)
const MUTED: Color = Color(0.55, 0.6, 0.66)
const RED: Color = Color(1.0, 0.25, 0.2)
const BLUE: Color = Color(0.25, 0.55, 1.0)
static var CYAN: Color = Color(0.92, 0.94, 0.96)
const AMBER: Color = Color(1.0, 0.75, 0.2)

const FS_TITLE: int = 40
const FS_HEADING: int = 28
const FS_BODY: int = 22
const FS_SMALL: int = 18

static func build_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = FS_BODY
	for type in ["Label", "Button", "CheckBox", "HSlider", "ScrollContainer"]:
		t.set_color("font_color", type, TEXT)
		t.set_font_size("font_size", type, FS_SMALL if type == "HSlider" else FS_BODY)
	_button_styles(t)
	_label_style(t)
	_slider_style(t)
	_scroll_style(t)
	_checkbox_style(t)
	return t

static func _button_styles(t: Theme) -> void:
	var normal := StyleBoxFlat.new()
	_fill_border(normal, PANEL, MUTED, 2)
	var hover := StyleBoxFlat.new()
	_fill_border(hover, PANEL, CYAN, 2)
	var focus := StyleBoxFlat.new()
	_fill_border(focus, PANEL, CYAN, 2)
	var pressed := StyleBoxFlat.new()
	_fill_border(pressed, Color(0.12, 0.15, 0.19, 0.95), CYAN, 2)
	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("focus", "Button", focus)
	t.set_stylebox("pressed", "Button", pressed)

static func _label_style(t: Theme) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0, 0, 0, 0)
	t.set_stylebox("normal", "Label", normal)

static func _slider_style(t: Theme) -> void:
	var bg := StyleBoxFlat.new()
	_fill_border(bg, Color(0.1, 0.12, 0.15, 0.9), MUTED, 1)
	var fill := StyleBoxFlat.new()
	_fill_border(fill, CYAN, CYAN, 1)
	var grabber := StyleBoxFlat.new()
	_fill_border(grabber, TEXT, CYAN, 1)
	t.set_stylebox("slider", "HSlider", bg)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", grabber)

static func _scroll_style(t: Theme) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0)
	t.set_stylebox("panel", "ScrollContainer", bg)

static func _checkbox_style(t: Theme) -> void:
	var normal := StyleBoxFlat.new()
	_fill_border(normal, Color(0.1, 0.12, 0.15, 0.9), MUTED, 2)
	var checked := StyleBoxFlat.new()
	_fill_border(checked, Color(0.1, 0.12, 0.15, 0.9), CYAN, 2)
	t.set_stylebox("normal", "CheckBox", normal)
	t.set_stylebox("pressed", "CheckBox", checked)

static func _fill_border(sb: StyleBoxFlat, fill: Color, border: Color, width: int) -> void:
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(2)
	sb.set_content_margin_all(8)

static func make_panel(selected: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL if not selected else Color(0.1, 0.13, 0.17, 0.95)
	sb.border_color = MUTED
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(2)
	sb.set_content_margin_all(10)
	if selected:
		sb.set_border_width(SIDE_LEFT, 6)
		sb.set_border_color(CYAN)
	return sb

static func make_row_label(text: String, size: int = FS_HEADING, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

static func scanline_alpha() -> float:
	return 0.08

static func set_team(team: String) -> void:
	if team == "red":
		CYAN = Color(0.93, 0.33, 0.32)
	elif team == "blue":
		CYAN = Color(0.38, 0.62, 1.0)
	else:
		CYAN = Color(0.92, 0.94, 0.96)

static func accent() -> Color:
	return CYAN

static func self_test() -> bool:
	var t := build_theme()
	if t == null:
		return false
	var styles := {
		"Button": ["normal", "hover", "focus", "pressed"],
		"HSlider": ["slider", "grabber_area", "grabber_area_highlight"],
		"CheckBox": ["normal", "pressed"],
		"ScrollContainer": ["panel"],
		"Label": ["normal"],
	}
	for type in styles:
		for style in styles[type]:
			if not t.has_stylebox(style, type):
				return false
		if t.get_font_size("font_size", type) != (FS_SMALL if type == "HSlider" else FS_BODY):
			return false
		if t.get_color("font_color", type) != TEXT:
			return false
	if t.default_font_size != FS_BODY:
		return false
	var pn := make_panel(false)
	if pn == null:
		return false
	if pn.border_width_left != 2:
		return false
	if pn.border_color != MUTED:
		return false
	if pn.bg_color != PANEL:
		return false
	var ps := make_panel(true)
	if ps == null:
		return false
	if ps.border_width_left != 6:
		return false
	if ps.border_color != CYAN:
		return false
	var lbl := make_row_label("Test", FS_HEADING, TEXT)
	if lbl == null:
		return false
	var ok := lbl.text == "Test" and lbl.get_theme_font_size("font_size") == FS_HEADING
	ok = ok and lbl.get_theme_color("font_color") == TEXT
	ok = ok and absf(scanline_alpha() - 0.08) <= 0.0001
	lbl.free()
	return ok
