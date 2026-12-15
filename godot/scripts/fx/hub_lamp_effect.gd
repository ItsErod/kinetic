extends Node3D

@export var glow_intensity: float = 1.0
signal lamp_on
signal lamp_off

@onready var light_node := $Light

func _ready() -> void:
	if not has_method("set_glow_intensity"):
		return
	
	set_glow_intensity(glow_intensity)
	
	var hub_lamps = get_tree().get_nodes_in_group("hub_lamps")
	for lamp in hub_lamps:
		if lamp.has_method("_on_lamp_on"):
			lamp._on_lamp_on.connect(_on_lamp_on)
		if lamp.has_method("_on_lamp_off"):
			lamp._on_lamp_off.connect(_on_lamp_off)

func set_glow_intensity(intensity: float) -> void:
	if light_node != null:
		light_node.modulate.a = intensity

func _on_lamp_on() -> void:
	emit_signal("lamp_on")
	set_glow_intensity(glow_intensity)

func _on_lamp_off() -> void:
	emit_signal("lamp_off")
	set_glow_intensity(0.0)
