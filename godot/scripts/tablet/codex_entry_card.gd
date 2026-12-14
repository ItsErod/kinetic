extends Control
## Child of the tablet codex page. Call setup(entry) with {id, category, title, body}.

const _PANEL_BG := Color(0.06, 0.07, 0.09, 0.85)
const _PANEL_FOCUS := Color(0.10, 0.12, 0.16, 0.95)
const _TEXT := Color(0.92, 0.92, 0.90)
const _RED := Color(1.0, 0.25, 0.2)
const _BLUE := Color(0.25, 0.55, 1.0)
const _DIM := Color(0.55, 0.58, 0.62)

var _title: Label
var _tag: Label
var _body: RichTextLabel
var _panel: Panel
var _focus_bg: StyleBoxFlat
var _normal_bg: StyleBoxFlat
var _entry_id: String = ""
var _entry_category: String = ""

func _ready() -> void:
	_build()
	_apply_theme()
	_apply_focus_style(false)

func _build() -> void:
	_panel = Panel.new()
	_panel.name = "Panel"
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)

	var layout := VBoxContainer.new()
	layout.name = "Layout"
	layout.set_anchors_preset(Control.PRESET_FULL_RECT)
	layout.add_theme_constant_override("separation", 10)
	_panel.add_child(layout)

	_title = Label.new()
	_title.name = "Title"
	_title.text = "Untitled"
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	layout.add_child(_title)

	_tag = Label.new()
	_tag.name = "CategoryTag"
	_tag.text = ""
	_tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_tag.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	layout.add_child(_tag)

	_body = RichTextLabel.new()
	_body.name = "Body"
	_body.bbcode_enabled = true
	_body.scroll_active = true
	_body.fit_content = false
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(_body)

	_focus_bg = StyleBoxFlat.new()
	_focus_bg.bg_color = _PANEL_FOCUS
	_focus_bg.border_color = _BLUE
	_focus_bg.set_border_width_all(2)
	_focus_bg.set_corner_radius_all(6)

	_normal_bg = StyleBoxFlat.new()
	_normal_bg.bg_color = _PANEL_BG
	_normal_bg.border_color = Color(0.15, 0.16, 0.18, 1.0)
	_normal_bg.set_border_width_all(1)
	_normal_bg.set_corner_radius_all(6)

	_panel.add_theme_stylebox_override("panel", _normal_bg)

func _apply_theme() -> void:
	var theme_node := get_tree().get_first_node_in_group("tablet_theme")
	if theme_node == null:
		return
	if theme_node.has_method("apply_to"):
		theme_node.apply_to(self)
		return
	if "title_font_size" in theme_node:
		_title.add_theme_font_size_override("font_size", int(theme_node.title_font_size))
	if "tag_font_size" in theme_node:
		_tag.add_theme_font_size_override("font_size", int(theme_node.tag_font_size))
	if "body_font_size" in theme_node:
		_body.add_theme_font_size_override("normal_font_size", int(theme_node.body_font_size))
	if "text_color" in theme_node:
		_title.add_theme_color_override("font_color", theme_node.text_color)
		_tag.add_theme_color_override("font_color", theme_node.text_color)
		_body.add_theme_color_override("default_color", theme_node.text_color)
	if "accent_color" in theme_node:
		_focus_bg.border_color = theme_node.accent_color

func _apply_focus_style(focused: bool) -> void:
	if _panel == null:
		return
	if focused:
		_panel.add_theme_stylebox_override("panel", _focus_bg)
	else:
		_panel.add_theme_stylebox_override("panel", _normal_bg)

func _on_focus_entered() -> void:
	_apply_focus_style(true)

func _on_focus_exited() -> void:
	_apply_focus_style(false)

func setup(entry: Dictionary) -> void:
	_entry_id = str(entry.get("id", ""))
	_entry_category = str(entry.get("category", ""))
	_title.text = str(entry.get("title", "Untitled"))
	_tag.text = _entry_category
	_body.text = str(entry.get("body", ""))
	_body.scroll_to_line(0)
	_tag.add_theme_color_override("font_color", _category_color(_entry_category))

func _category_color(cat: String) -> Color:
	var c := cat.to_lower()
	if c == "red" or c == "hostile" or c == "combat":
		return _RED
	if c == "blue" or c == "friendly" or c == "ally":
		return _BLUE
	return _DIM

func get_entry_id() -> String:
	return _entry_id

func get_category() -> String:
	return _entry_category
