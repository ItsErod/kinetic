extends CanvasLayer

const QuietMode = preload("res://scripts/debug/quiet_mode.gd")

const LAYER = 100
const PROCESS_MODE = Node.PROCESS_MODE_ALWAYS

var readouts_box: VBoxContainer
var toggles_box: VBoxContainer
var actions_box: VBoxContainer
var readout_label: Label
var helpers: Array = []
var _input_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	if not OS.is_debug_build() and not OS.get_cmdline_args().has("debug-menu") and not OS.get_cmdline_user_args().has("debug-menu"):
		set_process(false)
		set_process_unhandled_input(false)
		hide()
		return

	layer = LAYER
	process_mode = PROCESS_MODE

	_input_setup()
	_build_ui()

	_input_mode = Input.get_mouse_mode()
	hide()
	visible = false

func _input_setup() -> void:
	# Register input action
	if not InputMap.has_action("debug_menu"):
		InputMap.add_action("debug_menu")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_F5
		InputMap.action_add_event("debug_menu", ev)

func _build_ui() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 16)
	panel.custom_minimum_size = Vector2(360, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.07, 0.09, 0.85)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var v_box := VBoxContainer.new()
	panel.add_child(v_box)

	var title := Label.new()
	title.text = "DEBUG (F5)"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.95, 0.95, 0.95))
	v_box.add_child(title)

	readouts_box = VBoxContainer.new()
	readouts_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	readouts_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v_box.add_child(readouts_box)

	readout_label = Label.new()
	readout_label.add_theme_font_size_override("font_size", 14)
	readout_label.add_theme_color_override("font_color", Color(0.95, 0.95, 0.95))
	readouts_box.add_child(readout_label)

	toggles_box = VBoxContainer.new()
	toggles_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toggles_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v_box.add_child(toggles_box)

	actions_box = VBoxContainer.new()
	actions_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v_box.add_child(actions_box)

	# Load helpers
	_load_helper("res://scripts/debug/debug_toggles.gd", toggles_box)
	_load_helper("res://scripts/debug/debug_actions.gd", actions_box)


func _load_helper(path: String, box: VBoxContainer) -> void:
	if not ResourceLoader.exists(path):
		return
	var s = load(path)
	if s == null:
		return
	var h = s.new()
	if h != null and h.has_method("build"):
		h.build(box, self)
		helpers.append(h)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_menu"):
		visible = not visible
		if visible:
			_input_mode = Input.get_mouse_mode()
			QuietMode.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else:
			QuietMode.set_mouse_mode(_input_mode)

func _process(delta: float) -> void:
	if not visible or readout_label == null:
		return

	var fps := Engine.get_frames_per_second()
	var frame_time := delta * 1000.0
	var player = get_tree().get_first_node_in_group("player")
	var psx = get_tree().get_first_node_in_group("psx_post")

	var readouts := PackedStringArray()
	readouts.append("FPS: " + str(fps))
	readouts.append("Frame Time: %.1f ms" % frame_time)

	var pos_text := "-"
	var vel_text := "-"
	var state_text := "-"
	if player != null:
		pos_text = str(player.global_position)
		if "velocity" in player:
			vel_text = str(player.velocity)
		if player.has_method("get_movement_state"):
			state_text = str(player.get_movement_state())
		elif "movement_state" in player:
			state_text = str(player.movement_state)
	readouts.append("Player Position: " + pos_text)
	readouts.append("Velocity: " + vel_text)
	readouts.append("Movement State: " + state_text)

	var mode_text := "Modern"
	if psx != null:
		if psx.has_method("is_enabled"):
			if psx.is_enabled():
				mode_text = "PSX"
		elif "enabled" in psx and psx.enabled:
			mode_text = "PSX"
	var method := str(ProjectSettings.get_setting("rendering/renderer/rendering_method", ""))
	readouts.append("Render Mode: " + mode_text + " (" + method + ")")

	readout_label.text = "\n".join(readouts)
