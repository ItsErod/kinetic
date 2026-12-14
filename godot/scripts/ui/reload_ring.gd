extends CanvasLayer
@export var layer := 21
@onready var tuning := preload("res://scripts/tuning.gd")
@onready var GUN_RELOAD := tuning.GUN_RELOAD if "GUN_RELOAD" in tuning else 1.8
@onready var reload_start_time := 0.0
@onready var flash_timer := Timer.new()

func _ready() -> void:
	group = "reload_ring"
	visible = false
	add_child(flash_timer)
	flash_timer.wait_time = 0.3
	flash_timer.one_shot = true
	flash_timer.timeout.connect(_on_flash_timeout)

func _process(delta: float) -> void:
	var gun := get_tree().get_first_node_in_group("gun")
	if gun != null and "reloading" in gun:
		if gun.reloading:
			reload_start_time = Time.get_ticks_msec()
			visible = true
		else:
			visible = false

func _draw() -> void:
	var center := Vector2(get_viewport_rect().size.x / 2, get_viewport_rect().size.y / 2)
	var radius := 30.0
	var width := 3.0
	var progress := (Time.get_ticks_msec() - reload_start_time) / (GUN_RELOAD * 1000.0)
	progress = clamp(progress, 0.0, 1.0)

	draw_circle(center, radius + width / 2, Color(0.9, 0.9, 0.9))  # off-white ring
	draw_arc(center, radius, 0, 2 * PI * progress, width, Color(0.25, 0.55, 1.0))  # blue accent progress

	if flash_timer.is_stopped():
		var gun := get_tree().get_first_node_in_group("gun")
		if gun != null and "ammo" in gun and "fire" in InputMap and InputMap.action_get_bool("fire") and gun.ammo == 0:
			flash_timer.start()

func _on_flash_timeout() -> void:
	visible = false

public func progress() -> float:
	return (Time.get_ticks_msec() - reload_start_time) / (GUN_RELOAD * 1000.0)
