extends Node3D
# Diegetic wrist tablet: a small 3D screen on the left forearm, raised and lowered with Tab.
# Main page also offers "PLAY: Team Deathmatch vs bots" (M) with a difficulty selector (N: easy, normal, hard
# = 0.2, 0.5, 0.8). It starts the match through the "tdm_match_flow" node (countdown, rules, results), or
# calls start_match on the "bot_manager" node directly when the flow part is missing.
# While a TDM match runs and the tablet is lowered, Tab toggles the tablet on a tap and holding it shows the
# scoreboard (handled by tdm_match_flow); otherwise Tab toggles on press as before.

const LOWERED_POS := Vector3(-0.2, -0.5, -0.35)
const LOWERED_ROT := Vector3(-60, 20, 0)
const RAISED_POS := Vector3(-0.07, -0.13, -0.36)
const RAISED_ROT := Vector3(0, 12, 0)
const CYAN := Color(0.3, 0.9, 1.0)
const DIFFICULTY_NAMES := ["EASY", "NORMAL", "HARD"]
const DIFFICULTY_VALUES := [0.2, 0.5, 0.8]
const TAP_TIME := 0.25

var camera: Camera3D = null
var vp: SubViewport = null
var device: Node3D = null
var raised: bool = false
var tween: Tween = null
var update_timer: float = 0.0

var speed_label: Label = null
var ammo_label: Label = null
var kills_label: Label = null
var challenge_label: Label = null
var result_label: Label = null
var tdm_label: Label = null
var difficulty_label: Label = null
var difficulty_index := 1
var _tab_down := false
var _tab_time := 0.0


func _ready() -> void:
	add_to_group("wrist_tablet")
	_register_range_start()
	_register_key("tdm_play", KEY_M)
	_register_key("tdm_difficulty", KEY_N)
	camera = get_tree().get_first_node_in_group("player_camera") as Camera3D
	if camera == null:
		return
	_build_viewport()
	_build_device()
	_update_labels()


func _build_viewport() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(512, 320)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = false
	add_child(vp)

	var root := Control.new()
	root.size = Vector2(512, 320)
	vp.add_child(root)

	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.05, 0.09)
	bg.position = Vector2.ZERO
	bg.size = Vector2(512, 320)
	root.add_child(bg)

	var box := VBoxContainer.new()
	box.position = Vector2(20, 16)
	box.size = Vector2(472, 288)
	box.add_theme_constant_override("separation", 2)
	root.add_child(box)

	_make_label(box, "KINETIC // WRIST LINK   TAB lower")
	speed_label = _make_label(box, "SPEED 0.0 m/s")
	ammo_label = _make_label(box, "AMMO 30")
	kills_label = _make_label(box, "TARGETS DOWN 0")
	challenge_label = _make_label(box, "ENTER start range challenge")
	result_label = _make_label(box, "")
	result_label.add_theme_font_size_override("font_size", 18)
	result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_label.custom_minimum_size = Vector2(472, 0)
	tdm_label = _make_label(box, "M  PLAY: Team Deathmatch vs bots")
	difficulty_label = _make_label(box, "N  DIFFICULTY NORMAL")


func _make_label(parent: Control, text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", CYAN)
	parent.add_child(l)
	return l


func _build_device() -> void:
	device = Node3D.new()
	device.name = "WristTablet"
	device.position = LOWERED_POS
	device.rotation_degrees = LOWERED_ROT

	# Dark frame
	var frame := MeshInstance3D.new()
	var frame_mesh := BoxMesh.new()
	frame_mesh.size = Vector3(0.26, 0.17, 0.015)
	frame.mesh = frame_mesh
	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.04, 0.045, 0.05)
	frame_mat.roughness = 0.6
	frame_mat.metallic = 0.4
	frame.material_override = frame_mat
	frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	device.add_child(frame)

	# Screen quad slightly in front of the frame
	var screen := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.24, 0.15)
	screen.mesh = quad
	screen.position = Vector3(0, 0, 0.0085)
	var screen_mat := StandardMaterial3D.new()
	screen_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	screen_mat.albedo_texture = vp.get_texture()
	screen_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	screen.material_override = screen_mat
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	device.add_child(screen)

	# Blue emissive strip on the bottom edge of the frame
	var strip := MeshInstance3D.new()
	var strip_mesh := BoxMesh.new()
	strip_mesh.size = Vector3(0.22, 0.006, 0.004)
	strip.mesh = strip_mesh
	strip.position = Vector3(0, -0.08, 0.009)
	var strip_mat := StandardMaterial3D.new()
	strip_mat.albedo_color = Color(0.2, 0.5, 1.0)
	strip_mat.emission_enabled = true
	strip_mat.emission = Color(0.2, 0.5, 1.0)
	strip_mat.emission_energy_multiplier = 3.0
	strip.material_override = strip_mat
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	device.add_child(strip)

	camera.add_child.call_deferred(device)


func _process(delta: float) -> void:
	if device == null:
		return
	_handle_tablet_key(delta)
	if raised and InputMap.has_action("tdm_play") and Input.is_action_just_pressed("tdm_play"):
		play_tdm()
	if raised and InputMap.has_action("tdm_difficulty") and Input.is_action_just_pressed("tdm_difficulty"):
		cycle_difficulty()
	if raised and not _tdm_active() and InputMap.has_action("range_start") and Input.is_action_just_pressed("range_start"):
		var ch = get_tree().get_first_node_in_group("range_challenge")
		if ch != null and ch.has_method("start_challenge"):
			ch.start_challenge()
	update_timer += delta
	if update_timer >= 0.1:
		update_timer = 0.0
		_update_labels()


## Tab: toggles on press normally. During a running TDM match with the tablet lowered it toggles on release
## of a short tap instead, so a hold can show the scoreboard.
func _handle_tablet_key(delta: float) -> void:
	if not InputMap.has_action("tablet"):
		return
	var tap_mode := _tdm_running() and not raised
	if Input.is_action_just_pressed("tablet"):
		_tab_down = true
		_tab_time = 0.0
		if not tap_mode:
			_tab_down = false
			_toggle()
		return
	if _tab_down:
		if Input.is_action_pressed("tablet"):
			_tab_time += delta
		else:
			_tab_down = false
			if _tab_time < TAP_TIME:
				_toggle()


func _tdm_flow() -> Node:
	return get_tree().get_first_node_in_group("tdm_match_flow")


func _tdm_running() -> bool:
	var flow := _tdm_flow()
	if flow != null and flow.has_method("is_running"):
		return bool(flow.is_running())
	var bm := get_tree().get_first_node_in_group("bot_manager")
	return bm != null and bm.has_method("is_running") and bool(bm.is_running())


func _tdm_active() -> bool:
	var flow := _tdm_flow()
	return flow != null and flow.has_method("is_active") and bool(flow.is_active())


func difficulty_value() -> float:
	return float(DIFFICULTY_VALUES[difficulty_index])


func cycle_difficulty() -> void:
	if _tdm_active():
		return
	difficulty_index = (difficulty_index + 1) % DIFFICULTY_VALUES.size()
	_update_labels()


## PLAY: Team Deathmatch vs bots.
func play_tdm() -> void:
	if _tdm_active():
		return
	var flow := _tdm_flow()
	if flow != null and flow.has_method("begin_match"):
		flow.begin_match(difficulty_value())
	else:
		var bm := get_tree().get_first_node_in_group("bot_manager")
		if bm != null and bm.has_method("start_match"):
			bm.start_match(5, "blue", difficulty_value())
	if raised:
		_toggle()


func _register_key(action: String, code: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	if not InputMap.action_has_event(action, ev):
		InputMap.action_add_event(action, ev)


func _update_tdm_labels(tree: SceneTree) -> void:
	if tdm_label == null:
		return
	var flow = tree.get_first_node_in_group("tdm_match_flow")
	var line := ""
	if flow != null and flow.has_method("status_line"):
		line = str(flow.status_line())
	elif _tdm_running():
		line = "TDM RUNNING"
	tdm_label.text = line if line != "" else "M  PLAY: Team Deathmatch vs bots"
	difficulty_label.text = "N  DIFFICULTY %s" % DIFFICULTY_NAMES[difficulty_index]
	if flow != null and flow.has_method("results_text") and flow.has_method("is_active") and bool(flow.is_active()):
		var res := str(flow.results_text())
		if res != "" and result_label != null:
			result_label.text = res.get_slice("\n", 0) + "  " + res.get_slice("\n", 1)


func _register_range_start() -> void:
	if not InputMap.has_action("range_start"):
		InputMap.add_action("range_start")
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_ENTER
	if not InputMap.action_has_event("range_start", ev):
		InputMap.action_add_event("range_start", ev)


func _toggle() -> void:
	raised = not raised
	var target_pos: Vector3 = RAISED_POS if raised else LOWERED_POS
	var target_rot: Vector3 = RAISED_ROT if raised else LOWERED_ROT
	if tween != null and tween.is_valid():
		tween.kill()
	tween = create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(device, "position", target_pos, 0.18)
	tween.tween_property(device, "rotation_degrees", target_rot, 0.18)


func _update_labels() -> void:
	if speed_label == null:
		return
	var tree := get_tree()

	var player = tree.get_first_node_in_group("player")
	if player != null and player is CharacterBody3D:
		var v: Vector3 = player.velocity
		var hs: float = Vector2(v.x, v.z).length()
		speed_label.text = "SPEED %.1f m/s" % hs
	else:
		speed_label.text = "SPEED -"

	var gun = tree.get_first_node_in_group("gun")
	var ammo = gun.get("ammo") if gun != null else null
	ammo_label.text = "AMMO %s" % (str(ammo) if ammo != null else "-")

	var range_node = tree.get_first_node_in_group("range")
	var kills = range_node.get("kills") if range_node != null else null
	kills_label.text = "TARGETS DOWN %s" % (str(kills) if kills != null else "-")

	_update_challenge_label(tree)
	_update_tdm_labels(tree)


func _update_challenge_label(tree: SceneTree) -> void:
	if challenge_label == null:
		return
	var ch = tree.get_first_node_in_group("range_challenge")
	if ch == null:
		challenge_label.text = "RANGE CHALLENGE -"
		if result_label != null:
			result_label.text = ""
		return
	var time_attack: bool = ch.has_method("is_time_attack") and ch.is_time_attack()
	if not time_attack:
		if result_label != null:
			result_label.text = ""
		if bool(ch.get("running")):
			challenge_label.text = "RUN %d PTS  %.1fs" % [int(ch.get("score")), float(ch.get("time_left"))]
		elif bool(ch.get("counting_down")):
			challenge_label.text = "RANGE CHALLENGE GET READY"
		else:
			challenge_label.text = "ENTER start range challenge  BEST %d" % int(ch.get("best_score"))
		return

	var best_ms: int = int(ch.get("best_time_ms"))
	if bool(ch.get("running")):
		var pen: int = int(ch.penalty_ms()) if ch.has_method("penalty_ms") else 0
		challenge_label.text = "TIME %s  PEN +%.1fs  %d/%d" % [
			_fmt(ch, int(ch.raw_ms()) if ch.has_method("raw_ms") else 0), pen / 1000.0,
			int(ch.get("kills")), int(ch.get("targets_total"))]
		if result_label != null:
			result_label.text = "MISS %d  SHOTS %d  BEST %s" % [int(ch.get("misses")), int(ch.get("shots_fired")),
				_fmt(ch, best_ms) if best_ms > 0 else "-"]
	elif bool(ch.get("counting_down")):
		challenge_label.text = "TIME ATTACK GET READY"
	else:
		var medal := str(ch.get("best_medal")).to_upper()
		challenge_label.text = "ENTER time attack  BEST %s %s" % [_fmt(ch, best_ms) if best_ms > 0 else "-", medal if best_ms > 0 else ""]
		if result_label != null:
			result_label.text = str(ch.get("result_line")) if bool(ch.get("has_result")) else ""


func _fmt(ch, ms: int) -> String:
	if ch != null and ch.has_method("format_ms"):
		return str(ch.format_ms(ms))
	return "%.3fs" % (ms / 1000.0)
