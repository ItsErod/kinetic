extends CanvasLayer
## KINETIC anim debug viewer (D27). F12 (action "anim_debug") opens a third person orbit camera on a test soldier built
## like a bot (game/soldier_factory.gd) and a panel to cycle state, team, armor and weapon, change playback speed, scrub
## the clip, set aim, pitch and firing, and draw a skeleton overlay. Readouts show the state, clip time, blend weights
## and the aim layer amounts. Closing it frees the soldier and gives the previous camera and mouse mode back.
## Right mouse drag orbits, the wheel zooms, Page Up and Page Down step the state. Joins group "anim_debug_viewer".
## Needs nothing else in the scene; with a node in group "player" the stage is set in front of it.

const SoldierFactory = preload("res://scripts/game/soldier_factory.gd")
const QuietMode = preload("res://scripts/debug/quiet_mode.gd")
const SoldierArmor = preload("res://scripts/game/soldier_armor.gd")
const AnimTuning = preload("res://scripts/game/anim_tuning.gd")
const WEAPON_MODELS := "res://scripts/game/weapon_models.gd"
const TEAMS: Array[String] = ["red", "blue", ""]
const ACTION := "anim_debug"

signal opened(soldier: Node3D)
signal closed

var is_open := false
var soldier: Node3D = null
var camera: Camera3D = null
var overlay: MeshInstance3D = null
var state_name := "idle"
var team := "red"
var armor: Dictionary = {}
var weapon := "carbine"
var speed := 1.0
var paused := false
var scrub := 0.0
var aim := 0.0
var pitch := 0.0
var firing := false
var show_skeleton := true
var show_body := true
var yaw := 200.0
var cam_pitch := -12.0
var distance := AnimTuning.VIEWER_CAM_DISTANCE

var _factory: Node = null
var _stage: Node3D = null
var _prev_camera: Camera3D = null
var _prev_mouse: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _dragging := false
var _panel: Control = null
var _labels: Dictionary = {}
var _readout: Label = null
var _scrub_slider: HSlider = null
var _overlay_mesh: ImmediateMesh = null


func _init() -> void:
	name = "AnimDebugViewer"
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("anim_debug_viewer")
	for slot in SoldierArmor.SLOTS:
		armor[slot] = str(SoldierArmor.DEFAULTS[slot])


func _ready() -> void:
	if not InputMap.has_action(ACTION):
		InputMap.add_action(ACTION)
		var ev := InputEventKey.new()
		ev.physical_keycode = AnimTuning.VIEWER_KEY
		InputMap.action_add_event(ACTION, ev)
	_build_ui()
	_panel.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(ACTION):
		toggle()
		get_viewport().set_input_as_handled()
		return
	if not is_open:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_dragging = mb.pressed
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom(-AnimTuning.VIEWER_ZOOM_STEP)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom(AnimTuning.VIEWER_ZOOM_STEP)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		orbit(-mm.relative.x * AnimTuning.VIEWER_CAM_DRAG, -mm.relative.y * AnimTuning.VIEWER_CAM_DRAG)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed:
		var k := (event as InputEventKey).physical_keycode
		if k == KEY_PAGEUP:
			cycle_state(-1)
		elif k == KEY_PAGEDOWN:
			cycle_state(1)


func toggle() -> void:
	if is_open:
		close()
	else:
		open()


func open() -> void:
	if is_open:
		return
	is_open = true
	_prev_camera = get_viewport().get_camera_3d() if is_inside_tree() else null
	_prev_mouse = Input.get_mouse_mode()
	QuietMode.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_stage = Node3D.new()
	_stage.name = "AnimViewerStage"
	add_child(_stage)
	_place_stage()
	camera = Camera3D.new()
	camera.name = "AnimViewerCamera"
	# Everything but the first person body (layer 19).
	camera.cull_mask = 0xFFFFF & ~(1 << (AnimTuning.BODY_LAYER_FIRST_PERSON - 1))
	_stage.add_child(camera)
	camera.current = true
	_overlay_mesh = ImmediateMesh.new()
	overlay = MeshInstance3D.new()
	overlay.name = "SkeletonOverlay"
	overlay.mesh = _overlay_mesh
	overlay.top_level = true
	overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.no_depth_test = true
	m.vertex_color_use_as_albedo = true
	m.render_priority = 10
	overlay.material_override = m
	_stage.add_child(overlay)
	rebuild()
	_panel.visible = true
	_refresh_labels()
	opened.emit(soldier)


func close() -> void:
	if not is_open:
		return
	is_open = false
	_dragging = false
	if _stage != null:
		_stage.queue_free()
	_stage = null
	soldier = null
	camera = null
	overlay = null
	if _factory != null:
		_factory.free()
		_factory = null
	if _prev_camera != null and is_instance_valid(_prev_camera) and _prev_camera.is_inside_tree():
		_prev_camera.current = true
	_prev_camera = null
	QuietMode.set_mouse_mode(_prev_mouse)
	_panel.visible = false
	closed.emit()


## Builds the test soldier again with the current team, armor and weapon.
func rebuild() -> void:
	if _stage == null:
		return
	if soldier != null and is_instance_valid(soldier):
		soldier.free()
	if _factory == null:
		_factory = SoldierFactory.new()
	_factory.set("default_weapon", weapon if weapon != "none" else "")
	soldier = _factory.call("build_soldier", team, armor)
	_stage.add_child(soldier)
	_set_body_visible(show_body)
	_apply_state()
	_update_camera()


func controller() -> AnimationTree:
	return SoldierFactory.controller_of(soldier)


func states() -> Array[String]:
	var ac := controller()
	if ac != null:
		return ac.call("states")
	var out: Array[String] = []
	for s in AnimTuning.STATES:
		out.append(str(s))
	return out


func set_state_name(s: String) -> void:
	state_name = s
	_apply_state()
	_refresh_labels()


func cycle_state(dir: int) -> void:
	var list := states()
	if list.is_empty():
		return
	var i := list.find(state_name)
	set_state_name(list[wrapi(i + dir, 0, list.size())])


func cycle_team(dir: int = 1) -> void:
	team = TEAMS[wrapi(TEAMS.find(team) + dir, 0, TEAMS.size())]
	if soldier != null:
		soldier.set("team", team)
	_refresh_labels()


## Steps one armor slot through its ids plus "none".
func cycle_armor(slot: String, dir: int = 1) -> void:
	var ids: Array = SoldierArmor.ids(slot).duplicate()
	ids.append("none")
	var cur := str(armor.get(slot, "none"))
	armor[slot] = str(ids[wrapi(ids.find(cur) + dir, 0, ids.size())])
	if soldier != null:
		soldier.call("set_armor", slot, str(armor[slot]))
		soldier.call("set_visual_layer", AnimTuning.BODY_LAYER_THIRD_PERSON)
	_refresh_labels()


## Weapon ids from game/weapon_models.gd (D31) when it exists, plus "none".
func weapon_ids() -> Array[String]:
	var out: Array[String] = []
	if ResourceLoader.exists(WEAPON_MODELS):
		var s := load(WEAPON_MODELS) as Script
		if s != null:
			var wm: Object = s.new()
			if wm.has_method("ids"):
				for id in wm.call("ids"):
					out.append(str(id))
			if wm is Node:
				(wm as Node).free()
	if out.is_empty():
		out.append("carbine")
	out.append("none")
	return out


func cycle_weapon(dir: int = 1) -> void:
	var ids := weapon_ids()
	weapon = ids[wrapi(ids.find(weapon) + dir, 0, ids.size())]
	rebuild()
	_refresh_labels()


func set_speed(v: float) -> void:
	speed = clampf(v, 0.0, 3.0)
	_apply_speed()


func set_paused(on: bool) -> void:
	paused = on
	_apply_speed()
	if paused:
		set_scrub(scrub)


## Scrub position as a fraction of the clip (pauses playback).
func set_scrub(t: float) -> void:
	scrub = clampf(t, 0.0, 1.0)
	var ac := controller()
	if ac == null:
		return
	if not paused:
		paused = true
		_apply_speed()
	ac.call("seek", scrub * float(ac.call("clip_length", ac.get("state"))))


func set_skeleton_visible(on: bool) -> void:
	show_skeleton = on
	if overlay != null:
		overlay.visible = on


func set_body_visible(on: bool) -> void:
	show_body = on
	_set_body_visible(on)


func orbit(dyaw: float, dpitch: float) -> void:
	yaw = fmod(yaw + dyaw, 360.0)
	cam_pitch = clampf(cam_pitch + dpitch, -80.0, 80.0)
	_update_camera()


func zoom(d: float) -> void:
	distance = clampf(distance + d, AnimTuning.VIEWER_CAM_MIN, AnimTuning.VIEWER_CAM_MAX)
	_update_camera()


## Inputs that put the soldier and its layers into a state (the controller is forced to it as well).
static func inputs_for(s: String) -> Dictionary:
	var d := {"speed": 0.0, "on_floor": true, "air_time": 0.0, "wallrun_side": 0.0}
	match s:
		"walk":
			d.merge({"speed": 4.0, "sprinting": false}, true)
		"sprint":
			d.merge({"speed": 9.0, "sprinting": true}, true)
		"crouch":
			d.merge({"speed": 2.0, "crouched": true}, true)
		"slide":
			d.merge({"speed": 8.0, "sliding": true, "crouched": true}, true)
		"slide_kick":
			d.merge({"speed": 8.0, "sliding": true, "slide_kick": true}, true)
		"jump":
			d.merge({"on_floor": false, "vel_local": Vector3(0, 4, -5), "air_time": 0.1}, true)
		"fall":
			d.merge({"on_floor": false, "vel_local": Vector3(0, -6, -3), "air_time": 0.7}, true)
		"wallrun_left":
			d.merge({"speed": 8.0, "wallrun_side": -1.0}, true)
		"wallrun_right":
			d.merge({"speed": 8.0, "wallrun_side": 1.0}, true)
		"mantle":
			d.merge({"mantling": true, "mantle_t": 0.5}, true)
		"vault":
			d.merge({"vaulting": true, "mantle_t": 0.5, "speed": 6.0}, true)
		"ledge_hang":
			d.merge({"ledge": true, "on_floor": false}, true)
		"roll":
			d.merge({"speed": 6.0}, true)
	return d


## Everything the panel shows, for the panel and tests.
func readout() -> Dictionary:
	var ac := controller()
	var out := {"open": is_open, "state": state_name, "team": team, "weapon": weapon, "speed": speed,
		"paused": paused, "armor": armor.duplicate()}
	if ac != null:
		out["playing"] = str(ac.get("state"))
		out["time"] = float(ac.call("play_position"))
		out["length"] = float(ac.call("clip_length", ac.get("state")))
		out["blend"] = ac.call("blend_weights")
	var a := SoldierFactory.aim_of(soldier) if soldier != null else null
	if a != null:
		out["aim"] = a.get("amounts")
	if soldier != null and soldier.has_method("tri_count"):
		out["tris"] = int(soldier.call("tri_count"))
	return out


func _process(_delta: float) -> void:
	if not is_open or soldier == null or not is_instance_valid(soldier):
		return
	var inp := inputs_for(state_name)
	inp["look_pitch"] = pitch
	inp["aim_amount"] = aim
	inp["aiming"] = aim > 0.5
	inp["firing"] = firing
	inp["team"] = team
	soldier.call("set_anim_state", inp)
	if show_skeleton:
		draw_skeleton()
	_update_readout()


## Redraws the skeleton overlay from the drawn pose (bone attachments follow the modified pose). Returns line count.
func draw_skeleton() -> int:
	if _overlay_mesh == null or soldier == null:
		return 0
	_overlay_mesh.clear_surfaces()
	var sk: Skeleton3D = soldier.get("skeleton")
	if sk == null:
		return 0
	var lines := 0
	_overlay_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in sk.get_bone_count():
		var att := sk.get_node_or_null(sk.get_bone_name(i) + "Part") as Node3D
		if att == null:
			continue
		var p := att.global_position
		var parent := sk.get_bone_parent(i)
		if parent >= 0:
			var patt := sk.get_node_or_null(sk.get_bone_name(parent) + "Part") as Node3D
			if patt != null:
				_overlay_mesh.surface_set_color(AnimTuning.VIEWER_BONE_COLOR)
				_overlay_mesh.surface_add_vertex(patt.global_position)
				_overlay_mesh.surface_add_vertex(p)
				lines += 1
		var j := AnimTuning.VIEWER_JOINT_SIZE
		for axis in [Vector3(j, 0, 0), Vector3(0, j, 0), Vector3(0, 0, j)]:
			_overlay_mesh.surface_set_color(AnimTuning.VIEWER_JOINT_COLOR)
			_overlay_mesh.surface_add_vertex(p - axis)
			_overlay_mesh.surface_add_vertex(p + axis)
	_overlay_mesh.surface_end()
	return lines


func _apply_state() -> void:
	var ac := controller()
	if ac == null:
		return
	soldier.call("set_anim_state", inputs_for(state_name))
	ac.call("force_state", state_name)
	_apply_speed()


func _apply_speed() -> void:
	var ac := controller()
	if ac != null:
		ac.set("debug_speed", 0.0 if paused else speed)


func _set_body_visible(on: bool) -> void:
	if soldier == null:
		return
	var sk := soldier.get_node_or_null("Skeleton3D")
	if sk == null:
		return
	for att in sk.get_children():
		if att is BoneAttachment3D:
			for c in att.get_children():
				if c is GeometryInstance3D:
					(c as GeometryInstance3D).visible = on


func _place_stage() -> void:
	var p: Node3D = null
	if is_inside_tree():
		p = get_tree().get_first_node_in_group("player") as Node3D
	if p != null and p.is_inside_tree():
		var fwd := -p.global_transform.basis.z
		fwd.y = 0.0
		fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
		var pos := p.global_position + fwd * AnimTuning.VIEWER_STAGE_DISTANCE
		_stage.global_transform = Transform3D(Basis.looking_at(-fwd), pos)
	else:
		_stage.position = AnimTuning.VIEWER_FALLBACK_POS


func _update_camera() -> void:
	if camera == null or _stage == null:
		return
	var target := Vector3(0, AnimTuning.VIEWER_CAM_HEIGHT, 0)
	var dir := Basis.from_euler(Vector3(deg_to_rad(cam_pitch), deg_to_rad(yaw), 0)) * Vector3(0, 0, 1)
	camera.position = target + dir * distance
	if camera.is_inside_tree():
		camera.look_at(_stage.to_global(target), Vector3.UP)


func _build_ui() -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -330
	panel.offset_right = -16
	panel.offset_top = 16
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.07, 0.09, 0.85)
	style.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	_panel = panel
	var v := VBoxContainer.new()
	panel.add_child(v)
	var title := Label.new()
	title.text = "ANIM VIEWER (F12)"
	title.add_theme_font_size_override("font_size", 18)
	v.add_child(title)
	_cycler(v, "state", func(d: int) -> void: cycle_state(d))
	_cycler(v, "team", func(d: int) -> void: cycle_team(d))
	for slot in SoldierArmor.SLOTS:
		var sl: String = slot
		_cycler(v, sl, func(d: int) -> void: cycle_armor(sl, d))
	_cycler(v, "weapon", func(d: int) -> void: cycle_weapon(d))
	_slider(v, "speed", 0.0, 3.0, speed, func(x: float) -> void: set_speed(x))
	_scrub_slider = _slider(v, "scrub", 0.0, 1.0, 0.0, func(x: float) -> void: set_scrub(x))
	_slider(v, "aim", 0.0, 1.0, aim, func(x: float) -> void: aim = x)
	_slider(v, "pitch", -1.2, 1.2, pitch, func(x: float) -> void: pitch = x)
	_check(v, "paused", paused, func(on: bool) -> void: set_paused(on))
	_check(v, "firing", firing, func(on: bool) -> void: firing = on)
	_check(v, "skeleton", show_skeleton, func(on: bool) -> void: set_skeleton_visible(on))
	_check(v, "body", show_body, func(on: bool) -> void: set_body_visible(on))
	_readout = Label.new()
	_readout.add_theme_font_size_override("font_size", 12)
	v.add_child(_readout)


func _cycler(parent: Control, key: String, step: Callable) -> void:
	var h := HBoxContainer.new()
	parent.add_child(h)
	var name_l := Label.new()
	name_l.text = key
	name_l.custom_minimum_size = Vector2(70, 0)
	h.add_child(name_l)
	var prev := Button.new()
	prev.text = "<"
	prev.pressed.connect(func() -> void: step.call(-1))
	h.add_child(prev)
	var val := Label.new()
	val.custom_minimum_size = Vector2(150, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(val)
	var next := Button.new()
	next.text = ">"
	next.pressed.connect(func() -> void: step.call(1))
	h.add_child(next)
	_labels[key] = val


func _slider(parent: Control, key: String, lo: float, hi: float, start: float, on_change: Callable) -> HSlider:
	var h := HBoxContainer.new()
	parent.add_child(h)
	var name_l := Label.new()
	name_l.text = key
	name_l.custom_minimum_size = Vector2(70, 0)
	h.add_child(name_l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.01
	s.value = start
	s.custom_minimum_size = Vector2(200, 0)
	s.value_changed.connect(func(x: float) -> void: on_change.call(x))
	h.add_child(s)
	return s


func _check(parent: Control, key: String, start: bool, on_toggle: Callable) -> void:
	var c := CheckBox.new()
	c.text = key
	c.button_pressed = start
	c.toggled.connect(func(on: bool) -> void: on_toggle.call(on))
	parent.add_child(c)


func _refresh_labels() -> void:
	var vals := {"state": state_name, "team": team if team != "" else "neutral", "weapon": weapon}
	for slot in SoldierArmor.SLOTS:
		vals[slot] = str(armor.get(slot, "none"))
	for k in vals:
		if _labels.has(k):
			(_labels[k] as Label).text = str(vals[k])


func _update_readout() -> void:
	if _readout == null:
		return
	var r := readout()
	var lines: Array[String] = []
	lines.append("playing %s  %.2f / %.2f s" % [str(r.get("playing", "")), float(r.get("time", 0.0)),
		float(r.get("length", 0.0))])
	var blend: Dictionary = r.get("blend", {})
	for k in blend:
		lines.append("  %s %.2f" % [str(k), float(blend[k])])
	var am: Dictionary = r.get("aim", {})
	if not am.is_empty():
		lines.append("aim %.2f  pitch %.0f  kick %.1f  lean %.1f" % [float(am.get("aim", 0.0)),
			float(am.get("pitch", 0.0)), float(am.get("kick", 0.0)), float(am.get("lean", 0.0))])
	lines.append("tris %d" % int(r.get("tris", 0)))
	_readout.text = "\n".join(lines)
	if _scrub_slider != null and not paused:
		var length := float(r.get("length", 0.0))
		_scrub_slider.set_value_no_signal(float(r.get("time", 0.0)) / length if length > 0.0 else 0.0)
