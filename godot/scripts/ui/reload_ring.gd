extends CanvasLayer
## Reload ring: a small radial progress ring at screen center while the gun reloads.

const Tuning = preload("res://scripts/tuning.gd")

var reload_start_time := 0.0
var was_reloading := false
var flash_timer := Timer.new()
var ring: Control = null


func _ready() -> void:
	layer = 21
	add_to_group("reload_ring")
	ring = Control.new()
	ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.visible = false
	ring.draw.connect(_draw_ring)
	add_child(ring)
	add_child(flash_timer)
	flash_timer.wait_time = 0.3
	flash_timer.one_shot = true
	flash_timer.timeout.connect(_on_flash_timeout)


func _process(_delta: float) -> void:
	var gun = get_tree().get_first_node_in_group("gun")
	if gun == null or not ("reloading" in gun):
		ring.visible = false
		return
	if gun.reloading:
		if not was_reloading:
			reload_start_time = Time.get_ticks_msec()
		ring.visible = true
	elif flash_timer.is_stopped():
		ring.visible = false
	was_reloading = gun.reloading
	if flash_timer.is_stopped() and "ammo" in gun and gun.ammo == 0 and not gun.reloading:
		if InputMap.has_action("fire") and Input.is_action_just_pressed("fire"):
			ring.visible = true
			flash_timer.start()
	if ring.visible:
		ring.queue_redraw()


func _draw_ring() -> void:
	var center: Vector2 = ring.size / 2.0
	var radius := 30.0
	var width := 3.0
	ring.draw_arc(center, radius, 0.0, TAU, 48, Color(0.9, 0.9, 0.9, 0.5), width)
	if not flash_timer.is_stopped():
		ring.draw_arc(center, radius, 0.0, TAU, 48, Color(1.0, 0.25, 0.2), width)
		return
	ring.draw_arc(center, radius, -PI / 2.0, -PI / 2.0 + TAU * progress(), 48, Color(0.25, 0.55, 1.0), width)


func _on_flash_timeout() -> void:
	ring.visible = false


func progress() -> float:
	if not was_reloading:
		return 0.0
	return clampf((Time.get_ticks_msec() - reload_start_time) / (Tuning.GUN_RELOAD * 1000.0), 0.0, 1.0)
