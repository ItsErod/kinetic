## A control node for displaying a countdown timer with customizable text and colors.
extends Control

## Holds the font size for the label text.
@export var font_size: int = 72
## Stores the color of the main text.
@export var text_color: Color = Color(1.0, 1.0, 1.0)
## Stores the accent color used at the end of the countdown.
@export var accent_color: Color = Color(1.0, 0.25, 0.2)

## Emitted when the countdown reaches zero.
signal finished

## Creates a new Timer instance.
@onready var timer := Timer.new()
## Creates a new Label instance.
@onready var label := Label.new()

## Initializes the timer, label, and sets up their properties.
func _ready() -> void:
	add_child(timer)
	add_child(label)
	
	timer.wait_time = 1.0
	timer.one_shot = true
	timer.timeout.connect(_on_timeout)
	
	label.rect_min_size = Vector2(font_size * 3, font_size * 2)
	label.alignment_horizontal = HORIZONTAL_ALIGNMENT_CENTER
	label.alignment_vertical = VERTICAL_ALIGNMENT_CENTER
	label.font_size = font_size
	label.text = ""
	label.color = text_color
	
	visible = false

## Starts the countdown with a specified number of seconds.
func start(seconds: int = 5) -> void:
	if not is_instance_valid(timer):
		return
	
	countdown = seconds
	visible = true
	_update_label()
	timer.start()

## Stops the countdown and hides the control.
func cancel() -> void:
	if not is_instance_valid(timer):
		return
	
	timer.stop()
	visible = false

## Updates the label's text based on the current countdown value.
func _update_label() -> void:
	if not is_instance_valid(label):
		return
	
	if countdown > 0:
		label.text = str(countdown)
	else:
		label.text = "GO"
		label.color = accent_color

## Handles the timeout signal from the timer to update the countdown.
func _on_timeout() -> void:
	if not is_instance_valid(timer) or not is_instance_valid(label):
		return
	
	countdown -= 1
	_update_label()
	
	if countdown >= 0:
		timer.start()
	else:
		emit_signal("finished")
		cancel()

var countdown: int = 0
