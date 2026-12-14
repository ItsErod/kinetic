extends Control

@export var font_size: int = 72
@export var text_color: Color = Color(1.0, 1.0, 1.0)
@export var accent_color: Color = Color(1.0, 0.25, 0.2)

signal finished

@onready var timer := Timer.new()
@onready var label := Label.new()

func _ready() -> void:
	add_child(timer)
	add_child(label)
	
	timer.wait_time = 1.0
	timer.one_shot = true
	timer.timeout.connect(_on_timeout)
	
	label.custom_minimum_size = Vector2(font_size * 3, font_size * 2)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.text = ""
	label.add_theme_color_override("font_color", text_color)
	
	visible = false

func start(seconds: int = 5) -> void:
	if not is_instance_valid(timer):
		return
	
	countdown = seconds
	visible = true
	_update_label()
	timer.start()

func cancel() -> void:
	if not is_instance_valid(timer):
		return
	
	timer.stop()
	visible = false

func _update_label() -> void:
	if not is_instance_valid(label):
		return
	
	if countdown > 0:
		label.text = str(countdown)
	else:
		label.text = "GO"
		label.add_theme_color_override("font_color", accent_color)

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
