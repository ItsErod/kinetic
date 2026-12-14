extends Label

@export var threshold: float = 0.25
@onready var tween := create_tween()

func _ready() -> void:
	self.color = Color(1.0, 1.0, 1.0, 0.0)
	self.visible = false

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

func pulse_alpha() -> void:
	tween.stop()
	tween.tween_property(self, "color:a", 0.0, 0.166).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "color:a", 1.0, 0.166).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.chain().tween_property(self, "color:a", 0.0, 0.166).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.chain().tween_property(self, "color:a", 1.0, 0.166).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.start()
	self.visible = true
