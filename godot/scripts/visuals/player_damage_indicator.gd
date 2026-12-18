extends CanvasLayer
## KINETIC player damage indicator (G967). Shows the damage amount near the screen centre for display_duration
## seconds and fades it out. Hits are grouped by damage type: a repeat hit of the same type within the display time
## adds to that type's number instead of stacking a new label. Grounded look: off white for bullets, the warm amber
## used for hazards, no neon. Works headless (labels only, no textures, no input).
## Use: add as a child, then call show_damage(amount, type), or let it pick up player damage_taken by itself.

signal indicator_shown(damage_type: String, total: float)

@export var display_duration: float = 1.2
@export var fade_time: float = 0.35
@export var color: Color = Color(0.92, 0.9, 0.86)
@export var type_colors: Dictionary = {"bullet": Color(0.92, 0.9, 0.86), "explosive": Color(0.95, 0.62, 0.25), "fall": Color(0.7, 0.72, 0.75)}
@export var font_size: int = 28
@export var row_spacing: float = 34.0

var _entries: Dictionary = {}  # type -> {label: Label, total: float, left: float}


func _ready() -> void:
	add_to_group("player_damage_indicator")
	add_to_group("damage_indicator")
	var player := get_tree().get_first_node_in_group("player")
	if player != null and player.has_signal("damage_taken"):
		player.connect("damage_taken", _on_player_damage)


func _on_player_damage(amount, _from = null) -> void:
	show_damage(float(amount), "bullet")


func show_damage(amount: float, damage_type: String = "bullet") -> void:
	if amount <= 0.0:
		return
	var e: Dictionary = _entries.get(damage_type, {})
	if e.is_empty():
		var label := Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", font_size)
		label.set_anchors_preset(Control.PRESET_CENTER)
		label.position.y += row_spacing * (_entries.size() + 1)
		add_child(label)
		e = {"label": label, "total": 0.0, "left": 0.0}
		_entries[damage_type] = e
	e["total"] = float(e["total"]) + amount
	e["left"] = display_duration
	var l: Label = e["label"]
	l.text = "-%d" % roundi(float(e["total"]))
	l.modulate = type_colors.get(damage_type, color)
	indicator_shown.emit(damage_type, float(e["total"]))


func total_for(damage_type: String) -> float:
	return float(_entries.get(damage_type, {}).get("total", 0.0))


func _process(delta: float) -> void:
	for t in _entries.keys():
		var e: Dictionary = _entries[t]
		e["left"] = float(e["left"]) - delta
		var l: Label = e["label"]
		if float(e["left"]) <= 0.0:
			l.queue_free()
			_entries.erase(t)
		elif float(e["left"]) < fade_time:
			l.modulate.a = float(e["left"]) / maxf(fade_time, 0.001)
