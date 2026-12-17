## A control node for displaying an entry with details like ID, title, author, date, and lock status.
extends Control

## Holds the data dictionary of the entry to be displayed.
@export var entry: Dictionary = {}
## Indicates whether the entry is locked.
@export var locked: bool = false

## Label for displaying the entry's ID.
@onready var label_id := Label.new()
## Label for displaying the entry's title.
@onready var label_title := Label.new()
## Label for displaying the entry's author.
@onready var label_author := Label.new()
## Label for displaying the entry's date.
@onready var label_date := Label.new()
@onready var lock_label := Label.new()
## ColorRect used as a visual indicator for the entry's collection.
@onready var collection_bar := ColorRect.new()

## Initializes the control node by setting its size and adding child nodes.
func _ready() -> void:
	set_size(Vector2(1280, 80))
	
	# Collection bar
	add_child(collection_bar)
	collection_bar.size_flags_horizontal = SIZE_EXPAND_FILL
	collection_bar.size_flags_vertical = SIZE_SHRINK_CENTER
	collection_bar.custom_minimum_size = Vector2(10, 0)
	collection_bar.position = Vector2(5, 40)
	
	# ID label
	add_child(label_id)
	label_id.text = "ID"
	label_id.add_theme_font_size_override("font_size", 26)
	label_id.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	label_id.position = Vector2(15, 10)
	
	# Title label
	add_child(label_title)
	label_title.add_theme_font_size_override("font_size", 24)
	label_title.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	label_title.position = Vector2(150, 10)
	
	# Author label
	add_child(label_author)
	label_author.add_theme_font_size_override("font_size", 22)
	label_author.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	label_author.position = Vector2(150, 40)
	
	# Date label
	add_child(label_date)
	label_date.add_theme_font_size_override("font_size", 22)
	label_date.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	label_date.position = Vector2(150, 70)
	
	# Lock label
	add_child(lock_label)
	lock_label.text = "LOCKED"
	lock_label.add_theme_font_size_override("font_size", 24)
	lock_label.add_theme_color_override("font_color", Color(1.0, 0.25, 0.2))
	lock_label.position = Vector2(150, 10)

## Sets up the entry display based on the provided data and lock status.
func setup(entry: Dictionary, locked: bool) -> void:
	self.entry = entry
	self.locked = locked
	
	if locked:
		label_id.visible = true
		label_title.visible = false
		lock_label.visible = true
	else:
		label_id.visible = true
		label_title.visible = true
		lock_label.visible = false
		
		label_title.text = entry.get("title", "")
	
	label_id.text = str(entry.get("id", 0))
	label_author.text = entry.get("author", "Unknown")
	label_date.text = entry.get("date", "Unknown")
	
	var corp_data = get_tree().get_first_node_in_group("corp_data")
	if corp_data and corp_data.has_method("colour_of"):
		var collection = entry.get("collection", "nfr")
		collection_bar.color = corp_data.colour_of(collection)
	else:
		collection_bar.color = Color(1.0, 1.0, 1.0)
