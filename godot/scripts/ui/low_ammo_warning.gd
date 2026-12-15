## A script for managing ammo display and low ammo warnings.
extends Label

## Threshold for low ammo warning as a ratio of magazine size.
@export var threshold: float = 0.25
## Tween object for smooth alpha transitions.
@onready var tween := create_tween()

## Initializes the label with transparent color and hidden state.
func _ready() -> void:
	self.color = Color(1.0, 1.0, 1.0, 0.0)
	self.visible = false

## Updates ammo display based on current magazine and its capacity.
func update_ammo(mag: int, mag_size: int) -> void:
	var ratio = mag / mag_size if mag_size > 0 else 0.0
	
	if ratio <= 0.0:
		set_text("RELOAD")
		self.color = Color(1.0, 0.25, 0.2)
		pulse_alpha()
	elif ratio <= threshold:
		set_text("LOW AMMO")
		self.color = Color(1.0, 0.75, 0.0)
		pulse_alpha()
	else:
		self.text = ""
		self.color.a = 1.0
		self.visible = false

## Pulses the alpha value of the label's color for visual emphasis.
func pulse_alpha() -> void:
	tween.stop()
	tween.tween_property(self, "color:a", 0.0, 0.166).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "color:a", 1.0, 0.166).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.chain().tween_property(self, "color:a", 0.0, 0.166).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.chain().tween_property(self, "color:a", 1.0, 0.166).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.start()
	self.visible = true
