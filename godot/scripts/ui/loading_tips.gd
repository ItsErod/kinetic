extends Control

@export var TIPS: PackedStringArray = [
	"Slide into a jump to keep speed.",
	"Wall run needs speed above 6.4.",
	"A low ledge vaults automatically.",
	"Hold jump near a wall.",
	"Reload while sliding.",
	"The wrist tablet on Tab.",
	"Use quickscope for precision shots.",
	"Jump off ledges for height advantage.",
	"Sprint to increase your movement speed.",
	"Press Crouch to reduce your profile.",
	"Fire while moving for better accuracy.",
	"Use aim assist for easier targeting.",
	"Quickswap between weapons with R.",
	"Interact with objects by pressing E.",
	"Check your ammo count before entering combat.",
	"Use cover to avoid enemy fire.",
	"Headshots deal more damage.",
	"Stay alert for incoming enemies.",
	"Communicate with your team using voice chat."
]

@onready var tip_label: Label = $TipLabel
@onready var progress_bar: ProgressBar = $ProgressBar
@onready var timer: Timer = $Timer

func _ready() -> void:
	tip_label.custom_minimum_size = Vector2(500, 100)
	tip_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip_label.text = ""
	
	progress_bar.min_value = 0
	progress_bar.max_value = 1
	progress_bar.value = 0
	
	timer.wait_time = 4.0
	timer.connect("timeout", Callable(self, "_on_timer_timeout"))
	
	set_process(true)

func show_tip(index: int = -1) -> void:
	if index == -1:
		index = randi() % TIPS.size()
	tip_label.text = TIPS[index]
	
	var tween = get_tree().create_tween()
	tween.tween_property(tip_label, "modulate:a", 1, 1.0)
	tween.chain().tween_property(tip_label, "modulate:a", 0, 1.0).call_deferred("_show_next_tip")

func start(interval: float = 4.0) -> void:
	timer.wait_time = interval
	timer.start()

func stop() -> void:
	timer.stop()

func set_progress(v: float) -> void:
	progress_bar.value = v

func _on_timer_timeout() -> void:
	show_tip()

func _process(delta: float) -> void:
	set_progress((timer.time_left / timer.wait_time))
