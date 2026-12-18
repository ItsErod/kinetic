extends Control

## Constants for the color palette
const BG_COLOR = Color(0.02, 0.04, 0.07)
const PANEL_COLOR = Color(0.06, 0.08, 0.11, 0.9)
const TEXT_COLOR = Color(0.92, 0.94, 0.96)
const MUTED_COLOR = Color(0.55, 0.6, 0.66)
const RED_COLOR = Color(1.0, 0.25, 0.2)
const BLUE_COLOR = Color(0.25, 0.55, 1.0)
const CYAN_COLOR = Color(0.3, 0.9, 1.0)
const AMBER_COLOR = Color(1.0, 0.75, 0.2)

## Constants for font sizes
const TITLE_SIZE = 40
const HEADING_SIZE = 28
const BODY_SIZE = 22
const SMALL_SIZE = 18

## Variables
@onready var scroll_container = ScrollContainer.new()
@onready var vbox_container = VBoxContainer.new()
var message_buffer: Array = []
var max_messages = 60

## Public variables
var page_title = "MESSAGES"

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = BG_COLOR
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	scroll_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	
	# Add the scroll container and vbox container to the scene tree
	add_child(scroll_container)
	scroll_container.add_child(vbox_container)
	
	# Initialize the scroll container settings
	scroll_container.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	vbox_container.custom_minimum_size = Vector2(0, 1000)
	
	# Add initial system messages
	add_message("SYSTEM", "TABLET LINK ESTABLISHED")
	add_message("SYSTEM", "NO NEW MESSAGES")
	
	# Connect signals from game events
	var game_events = get_tree().get_nodes_in_group("game_events")
	for event_node in game_events:
		if event_node.has_method("died"):
			event_node.died.connect(_on_died)
		if event_node.has_method("respawned"):
			event_node.respawned.connect(_on_respawned)
	
	# Join the tablet_messages group
	add_to_group("tablet_messages")

func refresh() -> void:
	scroll_container.get_v_scroll_bar().value = scroll_container.get_v_scroll_bar().max_value

func handle_action(action: String) -> bool:
	match action:
		"up":
			_scroll(-60)
			return true
		"down":
			_scroll(60)
			return true
		"accept":
			# Scroll to bottom on accept
			refresh()
			return true
		"back":
			# Do nothing on back
			return false
		_:
			return false

func add_message(sender: String, text: String, kind: String = "info") -> void:
	var time_dict = Time.get_time_dict_from_system()
	var timestamp = "%02d:%02d" % [time_dict.hour, time_dict.minute]
	var message_text = "%s - %s: %s" % [timestamp, sender, text]
	var label = Label.new()
	label.text = message_text
	label.add_theme_color_override("font_color", _get_kind_color(kind))
	vbox_container.add_child(label)
	message_buffer.append(message_text)
	if message_buffer.size() > max_messages:
		var oldest := vbox_container.get_child(0)
		vbox_container.remove_child(oldest)
		oldest.queue_free()
		message_buffer.pop_front()
	
	refresh()

func clear() -> void:
	for child in vbox_container.get_children():
		vbox_container.remove_child(child)
		child.queue_free()
	message_buffer.clear()

func self_test() -> bool:
	add_message("Test Sender", "This is a test message")
	add_message("Another Sender", "This is another test message")
	for i in range(58):
		add_message("Sender%d" % (i + 3), "Message %d" % (i + 3))
	return message_buffer.size() == 60 and vbox_container.get_child_count() == 60

## Private functions
func _scroll(delta: int) -> void:
	var scroll_bar = scroll_container.get_v_scroll_bar()
	var new_value = clamp(scroll_bar.value + delta, 0, scroll_bar.max_value)
	scroll_bar.value = new_value

func _get_kind_color(kind: String) -> Color:
	match kind:
		"info":
			return TEXT_COLOR
		"team":
			return BLUE_COLOR
		"enemy":
			return RED_COLOR
		"system":
			return AMBER_COLOR
		_:
			return TEXT_COLOR

func _on_died(runner, killer) -> void:
	if runner.has_method("get_name"):
		add_message("SYSTEM", "%s has died." % runner.get_name(), "system")

func _on_respawned(runner) -> void:
	if runner.has_method("get_name"):
		add_message("SYSTEM", "%s has respawned." % runner.get_name(), "system")
