extends Node3D
## KINETIC tablet rig (rerouted job c52, inbox M12): owns the arm and tablet pose for the ready room and the player
## camera. Joins group "tablet_rig".
##
## API:
##   func attach_to_camera(cam)          the arm and the tablet follow this camera (ready room camera or player camera)
##   func raise(), lower(), set_raised_instant(on), is_raised(), progress() -> float (0 lowered to 1 raised, eased)
##   signal raise_finished, lower_finished
##   var ready_room_mode := false        held up for good, stronger idle sway
##   var device                          the tablet_device (c50) whose UIRoot holds the TabletUI
##   static func self_test() -> bool     pose maths and the 75 to 80 percent framing
##
## The arm: the Duet arm (a node in group "tablet_arm", game/tablet_arm.gd, D37 and D97) when one exists or can be made
## (spawn_arm); otherwise a placeholder forearm built here (capsule forearm, box hand, dark sleeve, thin team strip,
## first person layer 19). The tablet device sits at the arm's HoloSocket: it unfolds from the wrist and settles on the
## camera axis at TABLET_RAISED_DISTANCE, scaled so its screen fills SCREEN_WIDTH_FRACTION of the window width (a
## hologram projected by the wrist device, per the D97 framing answer). Its rugged frame is hidden there.
## While raised: the camera dips (pitch, drop, fov pull, all undone on lower) and a CanvasLayer (60) blurs and darkens
## the world behind, leaving the tablet screen's rectangle sharp (shaders/tablet_bg_blur.gdshader). Tuning numbers:
## scripts/tablet/tablet_tuning.gd.

const TabletTuning = preload("res://scripts/tablet/tablet_tuning.gd")
const TabletMath = preload("res://scripts/tablet/tablet_math.gd")
const TabletDevice = preload("res://scripts/tablet/tablet_device.gd")
const AnimTuning = preload("res://scripts/game/anim_tuning.gd")
const DuetMaterials = preload("res://scripts/game/duet_materials.gd")
const TABLET_ARM_PATH := "res://scripts/game/tablet_arm.gd"
const BLUR_SHADER := "res://shaders/tablet_bg_blur.gdshader"

signal raise_finished
signal lower_finished

var ready_room_mode := false:
	set(v):
		ready_room_mode = v
		if v:
			set_raised_instant(true)
		if _arm != null and is_instance_valid(_arm) and _arm.has_method("set_ready_room"):
			_arm.call("set_ready_room", v)
## Make a Duet tablet arm when none exists (false forces the placeholder arm).
var spawn_arm := true
var camera: Camera3D = null
var device: Node3D = null
var team := ""

var _arm: Node = null            ## Duet tablet_arm, or null with the placeholder
var _spawned_arm := false
var _placeholder: Node3D = null
var _ph_socket: Marker3D = null
var _ph_holo: Marker3D = null
var _target := 0.0
var _from := 0.0
var _t := -1.0
var _len := 0.0
var _raise := 0.0                ## eased progress
var _time := 0.0
var _applied_pitch := 0.0
var _applied_drop := 0.0
var _applied_fov := 0.0
var _blur_layer: CanvasLayer = null
var _blur_rect: ColorRect = null
var _blur_mat: ShaderMaterial = null


func _init() -> void:
	name = "TabletRig"
	add_to_group("tablet_rig")


func _ready() -> void:
	if device == null:
		device = TabletDevice.new()
	if device.get_parent() == null:
		add_child(device)
	if camera == null:
		device.visible = false
	_set_layers(device, AnimTuning.BODY_LAYER_FIRST_PERSON)


func attach_to_camera(cam: Camera3D) -> void:
	_undo_dip()
	camera = cam
	_find_arm()
	if _arm != null:
		if _arm.has_method("attach_to_camera"):
			_arm.call("attach_to_camera", cam)
	else:
		_build_placeholder()
		if _placeholder.get_parent() != null:
			_placeholder.get_parent().remove_child(_placeholder)
		cam.add_child(_placeholder)
	if device != null and device.get_parent() != null:
		device.get_parent().remove_child(device)
	var holo := holo_socket()
	if holo != null:
		holo.add_child(device)
	else:
		cam.add_child(device)
	device.transform = Transform3D.IDENTITY
	if device.has_method("set_frame_visible"):
		device.call("set_frame_visible", false)
	_set_layers(device, AnimTuning.BODY_LAYER_FIRST_PERSON)
	_apply(0.0)


func uses_duet_arm() -> bool:
	return _arm != null and is_instance_valid(_arm)


func arm() -> Node:
	return _arm if uses_duet_arm() else _placeholder


func holo_socket() -> Node3D:
	if uses_duet_arm() and _arm.has_method("get_holo_socket"):
		return _arm.call("get_holo_socket") as Node3D
	return _ph_holo


func wrist_socket() -> Node3D:
	if uses_duet_arm() and _arm.has_method("get_wrist_socket"):
		return _arm.call("get_wrist_socket") as Node3D
	return _ph_socket


func raise() -> void:
	_start(1.0, TabletTuning.RAISE_TIME)
	if uses_duet_arm() and _arm.has_method("play_raise"):
		_arm.call("play_raise", TabletTuning.RAISE_TIME)


func lower() -> void:
	if ready_room_mode:
		return
	_start(0.0, TabletTuning.LOWER_TIME)
	if uses_duet_arm() and _arm.has_method("play_lower"):
		_arm.call("play_lower", TabletTuning.LOWER_TIME)


## Lowers even in ready room mode (used when leaving the ready room).
func force_lower() -> void:
	ready_room_mode = false
	lower()


func set_raised_instant(on: bool) -> void:
	_t = -1.0
	_target = 1.0 if on else 0.0
	_raise = _target
	if uses_duet_arm() and _arm.has_method("set_raise"):
		_arm.call("set_raise", _raise)
	_apply(0.0)


func is_raised() -> bool:
	return _raise >= 1.0 and _t < 0.0


func progress() -> float:
	return _raise


func set_team(t: String) -> void:
	team = t
	if uses_duet_arm() and _arm.has_method("set_team"):
		_arm.call("set_team", t)
	if _placeholder != null:
		var strip := _placeholder.find_child("TeamStrip", true, false) as MeshInstance3D
		if strip != null:
			strip.material_override = DuetMaterials.make("team_band", t)


func _start(to: float, time: float) -> void:
	_from = _raise
	_target = to
	_len = time * absf(to - _from)
	_t = 0.0
	if _len <= 0.0:
		_t = -1.0
		_raise = to
		_finish(to)


func _finish(to: float) -> void:
	if to >= 1.0:
		raise_finished.emit()
	else:
		lower_finished.emit()


func _process(delta: float) -> void:
	step(delta)


## Advances the raise animation by delta seconds and poses everything.
func step(delta: float) -> void:
	_time += delta
	if _t >= 0.0:
		_t += delta
		var k := clampf(_t / _len, 0.0, 1.0) if _len > 0.0 else 1.0
		_raise = lerpf(_from, _target, ease_cubic(k))
		if k >= 1.0:
			_t = -1.0
			_raise = _target
			_apply(delta)
			_finish(_target)
			return
	_apply(delta)


static func ease_cubic(k: float) -> float:
	return 4.0 * k * k * k if k < 0.5 else 1.0 - pow(-2.0 * k + 2.0, 3.0) * 0.5


func _apply(_delta: float) -> void:
	if camera == null or not is_instance_valid(camera):
		return
	if _arm == null:
		_pose_placeholder()
	_place_device()
	_apply_dip()
	_apply_blur()


## Device scale and visibility at the holo socket: grows with the unfold, full size fills the framing fraction.
func _place_device() -> void:
	if device == null:
		return
	var p := holo_progress()
	device.visible = p > 0.001
	var base := (device.call("screen_size_m") as Vector2).x if device.has_method("screen_size_m") else TabletTuning.SCREEN_M.x
	var want := holo_size_for_camera().x
	var s := maxf(want / base * maxf(p, 0.001), 0.0001)
	device.scale = Vector3.ONE * s
	device.position = Vector3.ZERO


func holo_progress() -> float:
	if uses_duet_arm() and _arm.has_method("holo_progress"):
		return float(_arm.call("holo_progress"))
	var k := clampf((_raise - AnimTuning.TABLET_HOLO_UNFOLD_START) / (1.0 - AnimTuning.TABLET_HOLO_UNFOLD_START), 0.0, 1.0)
	return ease_cubic(k)


## Screen size in metres at TABLET_RAISED_DISTANCE for the attached camera's current fov (fov pull included, so the
## framing holds at the fraction when fully raised) and viewport aspect.
func holo_size_for_camera() -> Vector2:
	var fov := AnimTuning.TABLET_FRAME_FOV
	var aspect := AnimTuning.TABLET_FRAME_ASPECT
	if camera != null and is_instance_valid(camera):
		fov = camera.fov
		if camera.is_inside_tree():
			var vs := camera.get_viewport().get_visible_rect().size
			if vs.y > 0.0:
				aspect = vs.x / vs.y
	return screen_size_for(fov, aspect)


## Screen size filling SCREEN_WIDTH_FRACTION of the window width at TABLET_RAISED_DISTANCE, in the 1280 x 800 shape,
## capped at TABLET_HOLO_MAX_HEIGHT of the window height.
static func screen_size_for(fov_deg: float, aspect: float, distance_m: float = AnimTuning.TABLET_RAISED_DISTANCE) -> Vector2:
	var view_h := 2.0 * distance_m * tan(deg_to_rad(fov_deg) * 0.5)
	var w := TabletTuning.SCREEN_WIDTH_FRACTION * view_h * aspect
	var shape := float(TabletTuning.SCREEN_PX.x) / float(TabletTuning.SCREEN_PX.y)
	var h := w / shape
	var max_h := AnimTuning.TABLET_HOLO_MAX_HEIGHT * view_h
	if h > max_h:
		h = max_h
		w = h * shape
	return Vector2(w, h)


## Share of the window width a screen width_m wide fills at distance_m for a vertical fov and aspect.
static func width_fraction(width_m: float, distance_m: float, fov_deg: float, aspect: float) -> float:
	var view_w := 2.0 * distance_m * tan(deg_to_rad(fov_deg) * 0.5) * aspect
	return width_m / view_w if view_w > 0.0 else 0.0


# --- Camera dip ---

func _apply_dip() -> void:
	var pitch := -deg_to_rad(TabletTuning.DIP_PITCH_DEG) * _raise
	var drop := -TabletTuning.DIP_DROP_M * _raise
	var fov := -TabletTuning.FOV_PULL_DEG * _raise
	camera.rotation.x += pitch - _applied_pitch
	camera.position.y += drop - _applied_drop
	camera.fov += fov - _applied_fov
	_applied_pitch = pitch
	_applied_drop = drop
	_applied_fov = fov


func _undo_dip() -> void:
	if camera != null and is_instance_valid(camera):
		camera.rotation.x -= _applied_pitch
		camera.position.y -= _applied_drop
		camera.fov -= _applied_fov
	_applied_pitch = 0.0
	_applied_drop = 0.0
	_applied_fov = 0.0


func dip_amounts() -> Vector3:
	return Vector3(rad_to_deg(_applied_pitch), _applied_drop, _applied_fov)


# --- Background blur ---

func _apply_blur() -> void:
	var k := _raise * TabletTuning.BLUR_STRENGTH
	if k <= 0.001:
		if _blur_layer != null:
			_blur_layer.queue_free()
			_blur_layer = null
			_blur_rect = null
			_blur_mat = null
		return
	if _blur_layer == null:
		_blur_layer = CanvasLayer.new()
		_blur_layer.name = "TabletBlur"
		_blur_layer.layer = TabletTuning.BLUR_CANVAS_LAYER
		add_child(_blur_layer)
		_blur_rect = ColorRect.new()
		_blur_rect.name = "Blur"
		_blur_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_blur_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_blur_mat = ShaderMaterial.new()
		if ResourceLoader.exists(BLUR_SHADER):
			_blur_mat.shader = load(BLUR_SHADER)
		_blur_mat.set_shader_parameter("blur_lod", TabletTuning.BLUR_LOD)
		_blur_mat.set_shader_parameter("darken", TabletTuning.BLUR_DARKEN)
		_blur_rect.material = _blur_mat
		_blur_layer.add_child(_blur_rect)
	_blur_mat.set_shader_parameter("strength", k)
	_blur_mat.set_shader_parameter("clear_rect", screen_rect_uv())


func blur_active() -> bool:
	return _blur_layer != null


## The device screen's rectangle on screen in UV (x0, y0, x1, y1), from its four corners, or zero when hidden.
func screen_rect_uv() -> Vector4:
	if device == null or not device.visible or camera == null or not camera.is_inside_tree():
		return Vector4.ZERO
	var scr := device.get("screen") as Node3D
	if scr == null or not scr.is_inside_tree():
		return Vector4.ZERO
	var half := (device.call("screen_size_m") as Vector2) * 0.5
	var vs := camera.get_viewport().get_visible_rect().size
	if vs.x <= 0.0 or vs.y <= 0.0:
		return Vector4.ZERO
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for c in [Vector3(-half.x, -half.y, 0), Vector3(half.x, -half.y, 0), Vector3(-half.x, half.y, 0), Vector3(half.x, half.y, 0)]:
		var w := scr.global_transform * (c as Vector3)
		if camera.is_position_behind(w):
			return Vector4.ZERO
		var p := camera.unproject_position(w) / vs
		lo = lo.min(p)
		hi = hi.max(p)
	return Vector4(lo.x, lo.y, hi.x, hi.y)


# --- Arm ---

func _find_arm() -> void:
	if _arm != null and is_instance_valid(_arm):
		return
	_arm = get_tree().get_first_node_in_group("tablet_arm") if is_inside_tree() else null
	if _arm == null and spawn_arm and ResourceLoader.exists(TABLET_ARM_PATH):
		var s: Variant = load(TABLET_ARM_PATH)
		if s is Script:
			_arm = (s as Script).new()
			_arm.name = "TabletArm"
			add_child(_arm)
			_spawned_arm = true
	if _arm != null:
		if ready_room_mode and _arm.has_method("set_ready_room"):
			_arm.call("set_ready_room", true)
		if team != "" and _arm.has_method("set_team"):
			_arm.call("set_team", team)


## Placeholder forearm: capsule forearm and box hand in a dark sleeve with a thin team strip, on layer 19.
func _build_placeholder() -> void:
	if _placeholder != null:
		return
	_placeholder = Node3D.new()
	_placeholder.name = "PlaceholderArm"
	var fore := MeshInstance3D.new()
	fore.name = "Forearm"
	var cap := CapsuleMesh.new()
	cap.radius = 0.038
	cap.height = 0.3
	fore.mesh = cap
	fore.rotation_degrees = Vector3(90, 0, 0)
	fore.position = Vector3(0, -0.02, 0.13)
	fore.material_override = DuetMaterials.make("fabric", team)
	_placeholder.add_child(fore)
	var hand := MeshInstance3D.new()
	hand.name = "Hand"
	var hb := BoxMesh.new()
	hb.size = Vector3(0.08, 0.03, 0.1)
	hand.mesh = hb
	hand.position = Vector3(0, -0.02, -0.06)
	hand.material_override = DuetMaterials.make("glove", team)
	_placeholder.add_child(hand)
	var strip := MeshInstance3D.new()
	strip.name = "TeamStrip"
	var sb := BoxMesh.new()
	sb.size = Vector3(0.079, 0.006, 0.02)
	strip.mesh = sb
	strip.position = Vector3(0, 0.017, 0.2)
	strip.material_override = DuetMaterials.make("team_band", team)
	_placeholder.add_child(strip)
	_ph_socket = Marker3D.new()
	_ph_socket.name = "WristSocket"
	_ph_socket.position = Vector3(0, 0.024, 0.04)
	_placeholder.add_child(_ph_socket)
	_ph_holo = Marker3D.new()
	_ph_holo.name = "HoloSocket"
	_set_layers(_placeholder, AnimTuning.BODY_LAYER_FIRST_PERSON)


## Placeholder pose: wrist from the hip (lowered) to TABLET_WRIST_RAISED_POS facing the eye, plus sway and breath.
func _pose_placeholder() -> void:
	if _placeholder == null:
		return
	var lowered := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-70)), Vector3(-0.2, -0.5, -0.15))
	var raised := Transform3D(Basis.looking_at(AnimTuning.TABLET_WRIST_RAISED_POS.normalized(), Vector3.UP),
		AnimTuning.TABLET_WRIST_RAISED_POS)
	var xf := lowered.interpolate_with(raised, _raise)
	var amp := TabletTuning.SWAY_AMP * (TabletTuning.READY_ROOM_SWAY if ready_room_mode else 1.0)
	xf.origin += TabletMath.sway_offset(_time, amp) + Vector3(0, TabletMath.breathing(_time) * TabletTuning.BREATH_AMP, 0)
	_placeholder.transform = xf
	_placeholder.visible = _raise > 0.02
	if _ph_holo.get_parent() != camera:
		if _ph_holo.get_parent() != null:
			_ph_holo.get_parent().remove_child(_ph_holo)
		camera.add_child(_ph_holo)
	var wrist := xf * _ph_socket.transform
	var settled := Transform3D(Basis.IDENTITY, Vector3(0, 0, -AnimTuning.TABLET_RAISED_DISTANCE))
	_ph_holo.transform = wrist.interpolate_with(settled, holo_progress())


static func _set_layers(n: Node, layer: int) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = 1 << (layer - 1)
	for c in n.get_children():
		_set_layers(c, layer)


func _exit_tree() -> void:
	_undo_dip()


static func self_test() -> bool:
	var ok := true
	# Framing: the raised screen fills 75 to 80 percent of the width at the default fov, 16:9 and 21:9 and 4:3.
	for aspect in [16.0 / 9.0, 21.0 / 9.0, 4.0 / 3.0]:
		var s := screen_size_for(AnimTuning.TABLET_FRAME_FOV, aspect)
		var f := width_fraction(s.x, AnimTuning.TABLET_RAISED_DISTANCE, AnimTuning.TABLET_FRAME_FOV, aspect)
		if aspect <= 16.0 / 9.0 + 0.01:
			ok = ok and f >= 0.75 and f <= 0.8
		else:
			ok = ok and f <= 0.8 and f > 0.5
		ok = ok and is_equal_approx(s.x / s.y, 1.6)
	# Width grows with fov and distance.
	ok = ok and screen_size_for(90.0, 16.0 / 9.0).x > screen_size_for(75.0, 16.0 / 9.0).x
	ok = ok and screen_size_for(75.0, 16.0 / 9.0, 0.5).x > screen_size_for(75.0, 16.0 / 9.0, 0.4).x
	# Ease: ends at 0 and 1, monotonic.
	ok = ok and is_zero_approx(ease_cubic(0.0)) and is_equal_approx(ease_cubic(1.0), 1.0)
	var prev := -1.0
	for i in 21:
		var e := ease_cubic(i / 20.0)
		ok = ok and e >= prev
		prev = e
	return ok
