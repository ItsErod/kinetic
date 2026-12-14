extends CanvasLayer

const LAYER = 100
const PROCESS_MODE = Node.PROCESS_MODE_ALWAYS

@onready var readouts_box: VBoxContainer
@onready var toggles_box: VBoxContainer
@onready var actions_box: VBoxContainer

var _input_mode: Input.MouseMode

func _ready() -> void:
	if not OS.is_debug_build() and not OS.get_cmdline_args().has("debug-menu") and not OS.get_cmdline_user_args().has("debug-menu"):
		set_process(false)
		set_process_unhandled_input(false)
		hide()
		return

	set_layer(LAYER)
	set_process_mode(PROCESS_MODE)

	_input_setup()
	_build_ui()

	# Register input action
	if not InputMap.has_action("debug_menu"):
		InputMap.add_action("debug_menu")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_F5
		InputMap.action_add_event("debug_menu", ev)

	# Connect unhandled input
	_input_mode = Input.get_mouse_mode()
	hide()
	visible = false

func _input_setup() -> void:
	if InputMap.has_action("debug_menu"):
		InputMap.action_add_event("debug_menu", InputEventKey.new().set_physical_keycode(KEY_F5))

func _build_ui() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_and_margins_preset(PanelContainer.ANCHORS_TOP_LEFT, PanelContainer.MARGINS_ALL, 16)
	panel.set_min_size(Vector2(360, 0))
	panel.set_style_box(StyleBoxFlat.new().set_color(Color(0.06, 0.07, 0.09, 0.85)))
	add_child(panel)

	var v_box := VBoxContainer.new()
	panel.add_child(v_box)

	var title := Label.new()
	title.text = "DEBUG (F5)"
	title.font_size = 20
	title.color = Color(0.95, 0.95, 0.95)
	v_box.add_child(title)

	var readouts_box := VBoxContainer.new()
	readouts_box.set_h_size_flags(SIZE_EXPAND)
	readouts_box.set_v_size_flags(SIZE_EXPAND)
	v_box.add_child(readouts_box)
	self.readouts_box = readouts_box

	var toggles_box := VBoxContainer.new()
	toggles_box.set_h_size_flags(SIZE_EXPAND)
	toggles_box.set_v_size_flags(SIZE_EXPAND)
	v_box.add_child(toggles_box)
	self.toggles_box = toggles_box

	var actions_box := VBoxContainer.new()
	actions_box.set_h_size_flags(SIZE_EXPAND)
	actions_box.set_v_size_flags(SIZE_EXPAND)
	v_box.add_child(actions_box)
	self.actions_box = actions_box

	# Load helpers
	var helpers := []
	if ResourceLoader.exists("res://scripts/debug/debug_toggles.gd"):
		var s := load("res://scripts/debug/debug_toggles.gd")
		var h := s.new()
		if h.has_method("build"):
			h.build(toggles_box, self)
			helpers.append(h)
		else:
			var label := Label.new()
			label.text = "(not built yet)"
			toggles_box.add_child(label)
	if ResourceLoader.exists("res://scripts/debug/debug_actions.gd"):
		var s := load("res://scripts/debug/debug_actions.gd")
		var h := s.new()
		if h.has_method("build"):
			h.build(actions_box, self)
			helpers.append(h)
		else:
			var label := Label.new()
			label.text = "(not built yet)"
			actions_box.add_child(label)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_menu"):
		visible = not visible
		if visible:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else:
			Input.set_mouse_mode(_input_mode)

func _process(delta: float) -> void:
	if not visible:
		return

	var fps := Engine.get_frames_per_second()
	var frame_time := delta * 1000
	var player := get_tree().get_first_node_in_group("player")
	var psx := get_tree().get_first_node_in_group("psx_post")

	var readouts := []
	readouts.append("FPS: " + str(fps))
	readouts.append("Frame Time: " + str(frame_time).format("%.1f") + " ms")
	readouts.append("Player Position: " + str(player.global_position))
	readouts.append("Velocity: " + (if "velocity" in player: str(player.velocity) else "-"))
	readouts.append("Movement State: " + (if player.has_method("get_movement_state"): str(player.get_movement_state()) else (if "movement_state" in player: str(player.movement_state) else "-")))
	readouts.append("Render Mode: " + (if psx.has_method("is_enabled"): (if psx.is_enabled(): "PSX" else "Modern") else (if "enabled" in psx: "PSX" else "Modern")) + " (" + ProjectSettings.get_setting("rendering/renderer/rendering_method") + ")")

	var readout_label := Label.new()
	readout_label.text = readouts.join("\n")
	readout_label.font_size = 14
	readout_label.color = Color(0.95, 0.95, 0.95)
	readouts_box.add_child(readout_label)
	if readouts_box.get_child_count() > 10:
		readouts_box.remove_child(readouts_box.get_child(0))
