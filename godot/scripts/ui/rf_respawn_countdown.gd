extends CanvasLayer
## Only the death fade covers the game view. The readout lives on the wrist display.

const Tuning = preload("res://scripts/tuning.gd")
const DIM_ALPHA := 0.4
const DISPLAY_COLOR := Color("201f1c")
const TEXT_COLOR := Color("e4be84")
const FONT_SIZE := 46
const MATCH_GROUPS := [&"match", &"match_state", &"tdm_match_flow"]

var _page: CanvasLayer
var _background: ColorRect
var _label: Label
var _tablet: Node
var _was_raised := false
var _remaining := 0.0
var _dead_player: Node


func _ready() -> void:
	hide()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, DIM_ALPHA)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_page = CanvasLayer.new()
	_page.hide()
	add_child(_page)
	_background = ColorRect.new()
	_background.color = DISPLAY_COLOR
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(_background)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", FONT_SIZE)
	_label.add_theme_color_override("font_color", TEXT_COLOR)
	_background.add_child(_label)
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("local_player")
	if player == null:
		player = get_tree().get_first_node_in_group("player")
	if player == null or not _is_dead(player):
		if visible:
			_finish()
		return

	if player != _dead_player:
		_dead_player = player
		_remaining = _respawn_delay()
		show()
	else:
		_remaining = maxf(0.0, _remaining - delta)
	_label.text = "REDEPLOYING IN %d" % ceili(_remaining)
	_show_tablet()


func _is_dead(player: Node) -> bool:
	if player.get_meta("dead", false):
		return true
	var health = player.call("get_health") if player.has_method("get_health") else player.get("health")
	return (health is float or health is int) and health <= 0


func _respawn_delay() -> float:
	for group in MATCH_GROUPS:
		var source := get_tree().get_first_node_in_group(group)
		if source == null:
			continue
		var delay = source.call("get_respawn_time") if source.has_method("get_respawn_time") else source.get("respawn_time")
		if (delay is float or delay is int) and is_finite(delay) and delay >= 0:
			return float(delay)
	return Tuning.RESPAWN_DELAY


func _show_tablet() -> void:
	var tablet := get_tree().get_first_node_in_group("wrist_tablet")
	if tablet == null or not tablet.has_method("_toggle") or not "raised" in tablet:
		_page.hide()
		return
	var screen := tablet.get("vp") as SubViewport
	if not is_instance_valid(screen) or not screen.is_inside_tree() or not is_instance_valid(tablet.get("device")):
		_page.hide()
		return
	if tablet != _tablet:
		_tablet = tablet
		_was_raised = tablet.get("raised")
	if not tablet.get("raised"):
		tablet.call("_toggle")
	if _page.custom_viewport != screen:
		_detach_screen()
		screen.tree_exiting.connect(_detach_screen)
		_page.custom_viewport = screen
		_background.size = Vector2(screen.size)
	_page.show()


func _detach_screen() -> void:
	_page.hide()
	var screen := _page.custom_viewport as SubViewport
	if is_instance_valid(screen) and screen.tree_exiting.is_connected(_detach_screen):
		screen.tree_exiting.disconnect(_detach_screen)
		_page.custom_viewport = get_viewport()


func _finish() -> void:
	hide()
	_detach_screen()
	if is_instance_valid(_tablet) and _tablet.is_inside_tree() and is_instance_valid(_tablet.get("device")):
		if _tablet.get("raised") != _was_raised and _tablet.has_method("_toggle"):
			_tablet.call("_toggle")
	_tablet = null
	_dead_player = null


func _exit_tree() -> void:
	if is_instance_valid(_page) and visible:
		_finish()
