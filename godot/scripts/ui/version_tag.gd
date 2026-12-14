extends CanvasLayer
## UI element for displaying the version tag in the bottom right corner.

@export var PANEL_COLOR := Color(0.06, 0.07, 0.09, 0.85)
@export var TEXT_COLOR := Color(1.0, 1.0, 0.9)
@export var FONT_SIZE := 13

var label: Label

func _ready() -> void:
	set_layer(110)
	add_to_group("version_tag")
	
	var panel := Panel.new()
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	panel.size_flags_vertical = SIZE_EXPAND_FILL
	panel.rect_min_size = Vector2(100, 40)
	panel.color = PANEL_COLOR
	add_child(panel)
	
	label = Label.new()
	label.text = ""
	label.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.valign = VALIGN_BOTTOM
	label.rect_min_size = Vector2(100, 40)
	label.add_theme_color_override("font_color", TEXT_COLOR)
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	panel.add_child(label)
	
	update_version_text()

func update_version_text() -> void:
	var version := ProjectSettings.get_setting("application/config/version", "dev")
	if FileAccess.file_exists("res://build_info.json"):
		var file := FileAccess.open("res://build_info.json", FileAccess.READ)
		var json_str := file.get_as_text()
		file.close()
		
		var parser := JSONParser.new()
		var error := parser.parse(json_str)
		if error == OK and parser.result is Dictionary:
			var data := parser.result as Dictionary
			if "version" in data:
				version = data["version"]
				if "sha" in data:
					version += " (" + data["sha"].left(7) + ")"
	
	set_text(version)

public func set_text(t: String) -> void:
	if label != null:
		label.text = t

public func get_text() -> String:
	return label.text if label != null else ""
