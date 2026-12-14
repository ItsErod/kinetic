## Child of the tablet host; page id "logs". Two level: list then detail.
extends Control

var page_title: String = "LOGS"

const BG := Color(0.02, 0.04, 0.07)
const PANEL := Color(0.06, 0.08, 0.11, 0.9)
const TEXT := Color(0.92, 0.94, 0.96)
const MUTED := Color(0.55, 0.6, 0.66)
const RED := Color(1.0, 0.25, 0.2)
const BLUE := Color(0.25, 0.55, 1.0)
const CYAN := Color(0.3, 0.9, 1.0)
const AMBER := Color(1.0, 0.75, 0.2)

const F_TITLE := 40
const F_HEADING := 28
const F_BODY := 22
const F_SMALL := 18

var _entries: Array = []
var _opened: Dictionary = {}
var _selected: int = 0
var _detail_index: int = -1
var _list_view: Control
var _detail_view: Control
var _rows: Array = []
var _list_scroll: ScrollContainer
var _list_box: VBoxContainer
var _detail_title: Label
var _detail_date: Label
var _detail_body: Label
var _detail_scroll: ScrollContainer
var _detail_box: VBoxContainer
var _hovered: int = -1

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	refresh()

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	_list_view = Control.new()
	_list_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_list_view.visible = true
	root.add_child(_list_view)

	var list_panel := PanelContainer.new()
	list_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	list_panel.add_theme_stylebox_override("panel", _panel_style())
	_list_view.add_child(list_panel)

	_list_scroll = ScrollContainer.new()
	_list_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_panel.add_child(_list_scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 4)
	_list_scroll.add_child(_list_box)

	_detail_view = Control.new()
	_detail_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_detail_view.visible = false
	root.add_child(_detail_view)

	var d_panel := PanelContainer.new()
	d_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	d_panel.add_theme_stylebox_override("panel", _panel_style())
	_detail_view.add_child(d_panel)

	_detail_scroll = ScrollContainer.new()
	_detail_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	d_panel.add_child(_detail_scroll)

	_detail_box = VBoxContainer.new()
	_detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_box.add_theme_constant_override("separation", 12)
	_detail_scroll.add_child(_detail_box)

	_detail_title = Label.new()
	_detail_title.add_theme_font_size_override("font_size", F_TITLE)
	_detail_title.add_theme_color_override("font_color", TEXT)
	_detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(_detail_title)

	_detail_date = Label.new()
	_detail_date.add_theme_font_size_override("font_size", F_SMALL)
	_detail_date.add_theme_color_override("font_color", MUTED)
	_detail_box.add_child(_detail_date)

	_detail_body = Label.new()
	_detail_body.add_theme_font_size_override("font_size", F_BODY)
	_detail_body.add_theme_color_override("font_color", TEXT)
	_detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_box.add_child(_detail_body)

func _panel_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = PANEL
	s.set_corner_radius_all(6)
	return s

func refresh() -> void:
	_entries = _load_entries()
	_rebuild_list()
	if _detail_index >= 0 and _detail_index < _entries.size():
		_show_detail(_detail_index)

func _load_entries() -> Array:
	var path := "res://scripts/tablet/tablet_log_data.gd"
	if ResourceLoader.exists(path):
		var res = load(path)
		if res != null and res.has_method("entries"):
			var arr: Array = res.entries()
			if arr.size() > 0:
				return arr
	return _placeholder()

func _placeholder() -> Array:
	return [
		{"id": "intake", "title": "Facility intake", "date": "2087-03-01", "body": "New personnel processed at the main intake bay. Standard orientation and clearance checks completed without incident."},
		{"id": "breach", "title": "Security breach", "date": "2087-03-14", "body": "An unauthorized access attempt was detected in sector 4. Containment protocols engaged and the area was sealed until further review."},
		{"id": "outage", "title": "Power outage", "date": "2087-03-22", "body": "A brief power fluctuation affected the lower decks. Backup generators restored full service within ninety seconds."},
		{"id": "maint", "title": "Maintenance report", "date": "2087-04-02", "body": "Quarterly maintenance of the reactor cooling loops completed. All readings nominal and within expected tolerances."},
		{"id": "research", "title": "Research update", "date": "2087-04-10", "body": "The materials lab reported a new alloy composition. Further trials are scheduled for next week."},
	]

func _rebuild_list() -> void:
	for r in _rows:
		if is_instance_valid(r):
			r.queue_free()
	_rows.clear()
	_selected = 0
	_hovered = -1
	for i in _entries.size():
		var e: Dictionary = _entries[i]
		var row := _make_row(e, i)
		_list_box.add_child(row)
		_rows.append(row)
	_update_rows()

func _make_row(e: Dictionary, idx: int) -> Control:
	var row := Control.new()
	row.custom_minimum_size = Vector2(0, 56)
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_theme_stylebox_override("normal", _row_style(false))
	row.add_theme_stylebox_override("hover", _row_style(true))
	row.add_theme_stylebox_override("selected", _row_style(true))
	row.add_theme_stylebox_override("focus", _row_style(true))

	var bar := ColorRect.new()
	bar.color = CYAN
	bar.custom_minimum_size = Vector2(4, 0)
	bar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bar.position = Vector2(0, 0)
	row.add_child(bar)

	var box := HBoxContainer.new()
	box.position = Vector2(14, 0)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 16)
	row.add_child(box)

	var title := Label.new()
	title.text = str(e.get("title", "Untitled"))
	title.add_theme_font_size_override("font_size", F_BODY)
	title.add_theme_color_override("font_color", TEXT)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(title)

	var date := Label.new()
	date.text = str(e.get("date", ""))
	date.add_theme_font_size_override("font_size", F_SMALL)
	date.add_theme_color_override("font_color", MUTED)
	date.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(date)

	row.gui_input.connect(_on_row_input.bind(idx))
	row.mouse_entered.connect(_on_row_hover.bind(idx))
	row.mouse_exited.connect(_on_row_unhover.bind(idx))
	return row

func _row_style(active: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = PANEL if not active else Color(0.1, 0.13, 0.17, 0.95)
	s.set_corner_radius_all(4)
	return s

func _on_row_input(event: InputEvent, idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_select(idx)
		_open(idx)

func _on_row_hover(idx: int) -> void:
	_hovered = idx
	_select(idx)

func _on_row_unhover(idx: int) -> void:
	if _hovered == idx:
		_hovered = -1

func _select(idx: int) -> void:
	if idx < 0 or idx >= _entries.size():
		return
	_selected = idx
	_update_rows()

func _update_rows() -> void:
	for i in _rows.size():
		var row: Control = _rows[i]
		var active: bool = i == _selected
		row.add_theme_stylebox_override("normal", _row_style(false))
		row.add_theme_stylebox_override("hover", _row_style(active))
		row.add_theme_stylebox_override("selected", _row_style(active))
		row.add_theme_stylebox_override("focus", _row_style(active))
		var bar: ColorRect = row.get_child(0)
		bar.color = CYAN if active else Color(0, 0, 0, 0)
		var box: HBoxContainer = row.get_child(1)
		var title: Label = box.get_child(0)
		var opened: bool = _is_opened(_entries[i])
		title.add_theme_color_override("font_color", MUTED if opened else TEXT)

func _is_opened(e: Dictionary) -> bool:
	var id: String = str(e.get("id", ""))
	return _opened.has(id)

func _open(idx: int) -> void:
	if idx < 0 or idx >= _entries.size():
		return
	_detail_index = idx
	var e: Dictionary = _entries[idx]
	var id: String = str(e.get("id", ""))
	_opened[id] = true
	_show_detail(idx)
	_list_view.visible = false
	_detail_view.visible = true
	_update_rows()

func _show_detail(idx: int) -> void:
	var e: Dictionary = _entries[idx]
	_detail_title.text = str(e.get("title", "Untitled"))
	_detail_date.text = str(e.get("date", ""))
	_detail_body.text = str(e.get("body", ""))
	_detail_scroll.scroll_vertical = 0

func _back_to_list() -> void:
	_detail_index = -1
	_detail_view.visible = false
	_list_view.visible = true
	_update_rows()

func handle_action(action: String) -> bool:
	if action == "back":
		if _detail_index >= 0:
			_back_to_list()
			return true
		return false
	if _detail_index >= 0:
		if action == "up":
			_detail_scroll.scroll_vertical = maxf(0.0, _detail_scroll.scroll_vertical - 60.0)
			return true
		if action == "down":
			_detail_scroll.scroll_vertical = _detail_scroll.scroll_vertical + 60.0
			return true
		return false
	if action == "up":
		if _entries.size() == 0:
			return false
		_selected = (_selected - 1 + _entries.size()) % _entries.size()
		_update_rows()
		return true
	if action == "down":
		if _entries.size() == 0:
			return false
		_selected = (_selected + 1) % _entries.size()
		_update_rows()
		return true
	if action == "accept":
		if _entries.size() == 0:
			return false
		_open(_selected)
		return true
	return false

func on_shown(args: Dictionary) -> void:
	refresh()

func self_test() -> bool:
	if _entries.size() == 0:
		return false
	if _list_view == null or _detail_view == null:
		return false
	if not handle_action("accept"):
		return false
	if _detail_index < 0:
		return false
	if not handle_action("back"):
		return false
	if _detail_index != -1:
		return false
	return true
