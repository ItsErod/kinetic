extends CanvasLayer

@onready var timer_label = Label.new()
@onready var best_label = Label.new()
@onready var split_list = VBoxContainer.new()

var start_time: int = -1
var running: bool = false

func _ready() -> void:
	add_to_group("range_timer_hud")
	timer_label.add_theme_color_override("font_color", Color(0.25, 0.55, 1.0))
	best_label.add_theme_color_override("font_color", Color(0.25, 0.55, 1.0))
	
	var challenge_node = get_tree().get_first_node_in_group("range_challenge")
	if challenge_node != null:
		if challenge_node.has_signal("run_started"):
			challenge_node.run_started.connect(start)
		if challenge_node.has_signal("run_finished"):
			challenge_node.run_finished.connect(stop)
	
	add_child(timer_label)
	add_child(best_label)
	add_child(split_list)
	
	timer_label.custom_minimum_size = Vector2(200, 50)
	best_label.custom_minimum_size = Vector2(200, 20)
	split_list.custom_minimum_size = Vector2(200, 100)
	
	timer_label.text = "00:00.000"
	best_label.text = "BEST 00:00.000"
	
	set_process(false)
	set_visible(false)

func _process(delta: float) -> void:
	if running:
		var elapsed_ms = Time.get_ticks_msec() - start_time
		timer_label.text = format_time(elapsed_ms)

func start() -> void:
	start_time = Time.get_ticks_msec()
	running = true
	set_visible(true)
	set_process(true)

func stop(time_ms: int = -1) -> int:
	if time_ms == -1:
		time_ms = Time.get_ticks_msec() - start_time
	running = false
	set_process(false)
	call_deferred("_hide_after_delay")
	return time_ms

func reset() -> void:
	timer_label.text = "00:00.000"
	best_label.text = "BEST 00:00.000"
	while split_list.get_child_count() > 0:
		var c = split_list.get_child(0)
		split_list.remove_child(c)
		c.queue_free()

func add_split(label: String) -> void:
	var split_label = Label.new()
	split_label.add_theme_color_override("font_color", Color(1.0, 0.25, 0.2))
	split_label.text = label
	split_list.add_child(split_label)

func set_best(ms: int) -> void:
	best_label.text = "BEST " + format_time(ms)

func _hide_after_delay() -> void:
	await get_tree().create_timer(4.0).timeout
	set_visible(false)

static func format_time(ms: int) -> String:
	var seconds: int = ms / 1000
	var minutes: int = seconds / 60
	seconds %= 60
	var milliseconds: int = ms % 1000
	return "%02d:%02d.%03d" % [minutes, seconds, milliseconds]
