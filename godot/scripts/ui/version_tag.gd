extends CanvasLayer
## UI element for displaying the version tag in the bottom right corner.

@export var PANEL_COLOR := Color(0.06, 0.07, 0.09, 0.85)
@export var TEXT_COLOR := Color(1.0, 1.0, 0.9)
@export var FONT_SIZE := 13

var label: Label

func _ready() -> void:
	layer = 110
	add_to_group("version_tag")

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_right = -8.0
	panel.offset_bottom = -8.0
	panel.custom_minimum_size = Vector2(100, 24)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.content_margin_left = 6.0
	style.content_margin_right = 6.0
	style.content_margin_top = 2.0
	style.content_margin_bottom = 2.0
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	label = Label.new()
	label.text = ""
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	label.add_theme_color_override("font_color", TEXT_COLOR)
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	panel.add_child(label)

	update_version_text()

func update_version_text() -> void:
	var version: String = str(ProjectSettings.get_setting("application/config/version", "dev"))
	if FileAccess.file_exists("res://build_info.json"):
		var file := FileAccess.open("res://build_info.json", FileAccess.READ)
		if file != null:
			var json_str := file.get_as_text()
			file.close()
			var data = JSON.parse_string(json_str)
			if data is Dictionary:
				if data.has("version"):
					version = str(data["version"])
					if data.has("sha"):
						version += " (" + str(data["sha"]).left(7) + ")"

	set_text(version)

func set_text(t: String) -> void:
	if label != null:
		label.text = t

func get_text() -> String:
	return label.text if label != null else ""
