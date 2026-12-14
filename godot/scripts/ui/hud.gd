extends CanvasLayer

@export var crosshair_color := Color(0.9, 0.9, 0.9)
@export var crosshair_outline_color := Color(0.06, 0.07, 0.09)
@export var crosshair_thickness := 2.0
@export var crosshair_dot_radius := 3.0
@export var spread_max := 20.0
@export var spread_decay_rate := 0.1

@export var ammo_text_color := Color(0.9, 0.9, 0.9)
@export var low_ammo_text_color := Color(1.0, 0.25, 0.2)
@export var reloading_text := "RELOADING"

var spread := 0.0
var ammo_timer := Timer.new()

func _ready() -> void:
	add_to_group("hud")
	$Crosshair.rect_min_size = Vector2(spread_max * 2 + crosshair_dot_radius * 2, spread_max * 2 + crosshair_dot_radius * 2)
	$AmmoCounter.add_child(ammo_timer)
	ammo_timer.wait_time = 0.1
	ammo_timer.connect("timeout", self, "_on_ammo_timer_timeout")
	ammo_timer.start()

func kick(amount: float) -> void:
	spread += amount
	if spread > spread_max:
		spread = spread_max

func _process(delta: float) -> void:
	spread -= spread_decay_rate * delta
	if spread < 0:
		spread = 0
	$Crosshair.queue_redraw()

func _draw() -> void:
	var center := $Crosshair.rect_size / 2
	var half_thickness := crosshair_thickness / 2
	var gap := spread
	draw_line(Vector2(center.x - gap, center.y), Vector2(center.x + gap, center.y), crosshair_outline_color, crosshair_thickness)
	draw_line(Vector2(center.x, center.y - gap), Vector2(center.x, center.y + gap), crosshair_outline_color, crosshair_thickness)
	draw_circle(center, crosshair_dot_radius, crosshair_color)

func _on_ammo_timer_timeout() -> void:
	var gun = get_tree().get_first_node_in_group("gun")
	var ammo_text := "--"
	var reserve_text := ""
	var weapon_name := ""

	if gun and "ammo" in gun and "mag_size" in gun and "reserve" in gun and "weapon_name" in gun:
		ammo_text = str(gun.get("ammo"))
		reserve_text = "/" + str(gun.get("reserve"))
		weapon_name = gun.get("weapon_name")

		if gun.get("reloading"):
			ammo_text = reloading_text

		var mag_size = gun.get("mag_size")
		if mag_size > 0 and gun.get("ammo") <= mag_size * 0.25:
			$AmmoCounter.color = low_ammo_text_color
		else:
			$AmmoCounter.color = ammo_text_color

	$AmmoCounter.text = weapon_name + "\n" + ammo_text + reserve_text

	var wrist_tablet = get_tree().get_first_node_in_group("wrist_tablet")
	if wrist_tablet and "is_open" in wrist_tablet and wrist_tablet.is_open:
		self.visible = false
	else:
		self.visible = true
