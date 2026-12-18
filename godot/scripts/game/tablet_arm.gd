extends Node3D
## KINETIC wrist tablet arm (D37, inbox M2, contract in docs/kb/briefs/tablet.md): a realistic left forearm, glove and
## sleeve on the shared soldier skeleton (game/soldier_body.gd, only the left arm shows), first person layer 19, that
## raises a wrist tablet in front of the camera. Group "tablet_arm".
## API: set_raise(t) (0 lowered at the hip, 1 raised in front), play_raise(time), play_lower(time), get_wrist_socket()
## -> Marker3D "WristSocket" (origin at the centre of the tablet back plate, +Z out of the screen toward the viewer,
## +Y up the screen, +X right), set_sway(strength), set_ready_room(on), attach_to_camera(cam), set_team(team).
## Signals raise_finished, lower_finished. Raised, the real size wrist device sits low and left (TABLET_WRIST_RAISED_POS)
## with its screen turned toward the eye, and get_holo_socket() -> Marker3D "HoloSocket" gives where the hologram goes:
## it unfolds out of the wrist socket (holo_progress() 0 to 1 from TABLET_HOLO_UNFOLD_START) and settles centred on
## the camera forward axis TABLET_RAISED_DISTANCE away, +Z toward the viewer. holo_size() gives its size in metres from
## the live camera fov and aspect (about 78 percent of the width, capped by height for ultrawide). The hologram plane
## itself belongs to the tablet device (Claude c50, c52). screen_fill_fraction() and screen_width_for_fraction() give
## the framing maths.
## It attaches itself to the camera in group "player_camera" (else the current camera) unless attach_to_camera was
## called. While raised it hides the viewmodel's left arm (group viewmodel_arms, TABLET_HIDE_VIEWMODEL).

const SoldierBody = preload("res://scripts/game/soldier_body.gd")
const AnimTuning = preload("res://scripts/game/anim_tuning.gd")

signal raise_finished
signal lower_finished

const ARM_BONES: Array[String] = ["LeftUpperArm", "LeftLowerArm", "LeftHand"]
## LeftUpperArm origin in body space at rest (Hips 0.9, Spine 0.12, Chest 0.2, LeftShoulder 0.2 and -0.06, arm -0.14).
const UPPER_ARM_REST := Vector3(-0.2, 1.42, 0.0)
const EYE := Vector3(0.0, 1.6, 0.0)

@export var auto_attach := true

var camera: Camera3D = null
var rig: Node3D = null
var body: Node3D = null
var socket: Marker3D = null
var holo_socket: Marker3D = null
var raise := 0.0
var sway := 1.0
var ready_room := false
var team := ""

var _anim_from := 0.0
var _anim_to := 0.0
var _anim_t := -1.0
var _anim_len := 0.0
var _time := 0.0
var _hidden_vm: Array[Node3D] = []
var _socket_local := Transform3D.IDENTITY


func _init() -> void:
	name = "TabletArm"
	add_to_group("tablet_arm")
	_socket_local = socket_in_forearm()
	rig = Node3D.new()
	rig.name = "TabletArmRig"
	body = SoldierBody.new()
	body.name = "TabletArmBody"
	rig.add_child(body)
	var sk: Skeleton3D = body.get("skeleton")
	for i in sk.get_bone_count():
		var b := sk.get_bone_name(i)
		if not (b in ARM_BONES):
			body.call("set_part_visible", b, false)
	body.call("set_visual_layer", AnimTuning.BODY_LAYER_FIRST_PERSON)
	socket = Marker3D.new()
	socket.name = "WristSocket"
	socket.transform = _socket_local
	var att := sk.get_node_or_null("LeftLowerArmPart")
	if att != null:
		att.add_child(socket)
	else:
		rig.add_child(socket)
	holo_socket = Marker3D.new()
	holo_socket.name = "HoloSocket"
	rig.add_child(holo_socket)
	add_child(rig)
	_apply_pose()


func _ready() -> void:
	set_process(true)


func _process(delta: float) -> void:
	if auto_attach and (camera == null or not is_instance_valid(camera)):
		_try_attach()
	step(delta)


## Moves the arm rig under a camera (the arm then lives in that camera's space).
func attach_to_camera(cam: Camera3D) -> void:
	camera = cam
	if rig.get_parent() != null:
		rig.get_parent().remove_child(rig)
	cam.add_child(rig)
	rig.transform = Transform3D.IDENTITY
	if team == "":
		var p := get_tree().get_first_node_in_group("player") if is_inside_tree() else null
		if p != null:
			set_team(_team_of(p))
	_apply_pose()


func get_wrist_socket() -> Node3D:
	return socket


## Where the hologram goes (camera space parent): unfolds from the wrist and settles on the camera axis.
func get_holo_socket() -> Node3D:
	return holo_socket


## How far the hologram has unfolded: 0 until TABLET_HOLO_UNFOLD_START of the raise, eased to 1 when fully raised.
func holo_progress() -> float:
	var k := clampf((raise - AnimTuning.TABLET_HOLO_UNFOLD_START) / (1.0 - AnimTuning.TABLET_HOLO_UNFOLD_START),
		0.0, 1.0)
	return ease_cubic(k)


## Hologram size in metres at TABLET_RAISED_DISTANCE for this camera (its fov and its viewport aspect), or for the
## framing defaults when there is none.
func holo_size(cam: Camera3D = null) -> Vector2:
	var c := cam if cam != null else camera
	var fov := AnimTuning.TABLET_FRAME_FOV
	var aspect := AnimTuning.TABLET_FRAME_ASPECT
	if c != null and is_instance_valid(c):
		fov = c.fov
		if c.is_inside_tree():
			var vs := c.get_viewport().get_visible_rect().size
			if vs.y > 0.0:
				aspect = vs.x / vs.y
	return holo_size_for(fov, aspect)


## Hologram size for a vertical fov and an aspect: TABLET_SCREEN_FRACTION of the width, no taller than
## TABLET_HOLO_MAX_HEIGHT of the height, in the TABLET_HOLO_ASPECT shape.
static func holo_size_for(fov_deg: float, aspect: float, distance_m: float = AnimTuning.TABLET_RAISED_DISTANCE) -> Vector2:
	var w := screen_width_for_fraction(AnimTuning.TABLET_SCREEN_FRACTION, distance_m, fov_deg, aspect)
	var h := w / AnimTuning.TABLET_HOLO_ASPECT
	var max_h := AnimTuning.TABLET_HOLO_MAX_HEIGHT * 2.0 * distance_m * tan(deg_to_rad(fov_deg) * 0.5)
	if h > max_h:
		h = max_h
		w = h * AnimTuning.TABLET_HOLO_ASPECT
	return Vector2(w, h)


## The raised wrist socket in camera space (before sway): at TABLET_WRIST_RAISED_POS, screen +Z toward the eye.
static func wrist_raised() -> Transform3D:
	var p := AnimTuning.TABLET_WRIST_RAISED_POS
	var b := Basis.looking_at(p.normalized(), Vector3.UP)
	b = b * Basis(Vector3.BACK, deg_to_rad(AnimTuning.TABLET_WRIST_ROLL))
	return Transform3D(b, p)


## The hologram's settled place in camera space: on the forward axis, facing the camera.
static func holo_settled() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, 0, -AnimTuning.TABLET_RAISED_DISTANCE))


func set_team(t: String) -> void:
	team = t
	body.set("team", t)


## Instant pose, 0 lowered at the hip to 1 raised in front. Cancels a running raise or lower.
func set_raise(t: float) -> void:
	_anim_t = -1.0
	raise = clampf(t, 0.0, 1.0)
	_apply_pose()


func is_raised() -> bool:
	return raise >= 1.0 and _anim_t < 0.0


func play_raise(time: float = AnimTuning.TABLET_RAISE_TIME) -> void:
	_start(1.0, time)


func play_lower(time: float = AnimTuning.TABLET_LOWER_TIME) -> void:
	_start(0.0, time)


func set_sway(strength: float) -> void:
	sway = maxf(strength, 0.0)


## Ready room: the arm is held up (raised at once) with stronger idle sway. Lower it with play_lower when leaving.
func set_ready_room(on: bool) -> void:
	ready_room = on
	if on:
		set_raise(1.0)


## Advances the raise animation and the idle sway by delta seconds and poses the arm.
func step(delta: float) -> void:
	_time += delta
	if _anim_t >= 0.0:
		_anim_t += delta
		var k := clampf(_anim_t / _anim_len, 0.0, 1.0) if _anim_len > 0.0 else 1.0
		raise = lerpf(_anim_from, _anim_to, ease_cubic(k))
		if k >= 1.0:
			_anim_t = -1.0
			raise = _anim_to
			_apply_pose()
			if _anim_to >= 1.0:
				raise_finished.emit()
			else:
				lower_finished.emit()
			return
	_apply_pose()


## Cubic ease in and out.
static func ease_cubic(k: float) -> float:
	return 4.0 * k * k * k if k < 0.5 else 1.0 - pow(-2.0 * k + 2.0, 3.0) * 0.5


## Share of the window width a screen of width_m fills at distance_m, for a vertical fov (Godot keep height).
static func screen_fill_fraction(width_m: float, distance_m: float, fov_deg: float = AnimTuning.TABLET_FRAME_FOV,
		aspect: float = AnimTuning.TABLET_FRAME_ASPECT) -> float:
	var view_w := 2.0 * distance_m * tan(deg_to_rad(fov_deg) * 0.5) * aspect
	return width_m / view_w if view_w > 0.0 else 0.0


## Screen width needed to fill a share of the window width at distance_m.
static func screen_width_for_fraction(fraction: float = AnimTuning.TABLET_SCREEN_FRACTION,
		distance_m: float = AnimTuning.TABLET_RAISED_DISTANCE, fov_deg: float = AnimTuning.TABLET_FRAME_FOV,
		aspect: float = AnimTuning.TABLET_FRAME_ASPECT) -> float:
	return fraction * 2.0 * distance_m * tan(deg_to_rad(fov_deg) * 0.5) * aspect


## The WristSocket in LeftLowerArm bone space: the bone runs elbow to wrist down its -Y, its +Z is the back of the
## forearm (the side the tablet straps to).
static func socket_in_forearm() -> Transform3D:
	var d := AnimTuning.TABLET_FOREARM_DIR.normalized()
	# Forearm axes in socket space: -Y along d, +Z as close to the screen normal as d allows.
	var y := -d
	var z := (Vector3.BACK - y * Vector3.BACK.dot(y)).normalized()
	var x := y.cross(z)
	var forearm_in_socket := Transform3D(Basis(x, y, z), Vector3.ZERO)
	# Socket origin: along the forearm from the elbow, then out over the back of the forearm.
	forearm_in_socket.origin = -z * AnimTuning.TABLET_SOCKET_DEPTH - d * AnimTuning.TABLET_SOCKET_ALONG
	return forearm_in_socket.affine_inverse()


## Socket target in camera space for the current raise and sway.
func socket_target() -> Transform3D:
	var body_xf := _upright_body()
	var lowered := body_xf * Transform3D(Basis.IDENTITY, UPPER_ARM_REST + Vector3(0, -AnimTuning.TABLET_UPPER_ARM, 0)) \
		* _socket_local
	var raised := wrist_raised()
	var s := sway * (AnimTuning.TABLET_READY_ROOM_SWAY if ready_room else 1.0) * raise
	if s > 0.0:
		var br := sin(TAU * AnimTuning.TABLET_BREATH_HZ * _time) * AnimTuning.TABLET_BREATH_AMP
		var sw := sin(TAU * AnimTuning.TABLET_SWAY_HZ * _time)
		var sw2 := sin(TAU * AnimTuning.TABLET_SWAY_HZ * 1.7 * _time + 1.3)
		raised.origin += Vector3(sw * AnimTuning.TABLET_SWAY_AMP, br, sw2 * AnimTuning.TABLET_SWAY_AMP * 0.5) * s
		var wobble := Vector3(sw2, sw, sw * 0.5) * deg_to_rad(AnimTuning.TABLET_SWAY_ROT) * s
		raised.basis = raised.basis * Basis.from_euler(wobble)
	return lowered.interpolate_with(raised, raise)


## The hidden body's transform in camera space: upright (camera yaw only), eye at the camera.
func _upright_body() -> Transform3D:
	var cam_basis := Basis.IDENTITY
	if camera != null and is_instance_valid(camera) and camera.is_inside_tree():
		cam_basis = camera.global_basis.orthonormalized()
	var fwd := cam_basis * Vector3.FORWARD
	fwd.y = 0.0
	var yaw := Basis.IDENTITY
	if fwd.length() > 0.001:
		yaw = Basis.looking_at(fwd.normalized(), Vector3.UP)
	var b := cam_basis.inverse() * yaw
	return Transform3D(b, -(b * EYE))


func _apply_pose() -> void:
	if body == null:
		return
	var sk: Skeleton3D = body.get("skeleton")
	var target := socket_target()
	var forearm := target * _socket_local.affine_inverse()
	var body_xf := _upright_body()
	var elbow_c := forearm.origin
	var shoulder_c := body_xf * UPPER_ARM_REST
	var dir_c := elbow_c - shoulder_c
	if dir_c.length() < 0.001:
		dir_c = body_xf.basis * Vector3.DOWN
	dir_c = dir_c.normalized()
	# Slide the hidden body so the upper arm starts TABLET_UPPER_ARM from the elbow, toward the real shoulder.
	var ua_c := elbow_c - dir_c * AnimTuning.TABLET_UPPER_ARM
	body_xf.origin += ua_c - body_xf * UPPER_ARM_REST
	body.transform = body_xf
	var inv := body_xf.basis.inverse()
	var dir_b := (inv * dir_c).normalized()
	var ua_basis := Basis(Quaternion(Vector3.DOWN, dir_b)) if not dir_b.is_equal_approx(Vector3.DOWN) else Basis.IDENTITY
	var fa_basis := (inv * forearm.basis).orthonormalized()
	_set_rot(sk, "LeftUpperArm", ua_basis)
	_set_rot(sk, "LeftLowerArm", ua_basis.inverse() * fa_basis)
	_set_rot(sk, "LeftHand", Basis.from_euler(AnimTuning.TABLET_HAND_BEND * (PI / 180.0)))
	rig.visible = raise >= AnimTuning.TABLET_HIDE_BELOW
	if holo_socket != null:
		holo_socket.transform = target.interpolate_with(holo_settled(), holo_progress())
	_update_viewmodel()


static func _set_rot(sk: Skeleton3D, bone: String, b: Basis) -> void:
	var i := sk.find_bone(bone)
	if i >= 0:
		sk.set_bone_pose_rotation(i, b.get_rotation_quaternion())


func _update_viewmodel() -> void:
	var up := raise >= AnimTuning.TABLET_HIDE_BELOW
	if up and _hidden_vm.is_empty() and is_inside_tree():
		var vm := get_tree().get_first_node_in_group("viewmodel_arms")
		if vm != null and "segments" in vm:
			var segs: Dictionary = vm.get("segments")
			for k in AnimTuning.TABLET_HIDE_VIEWMODEL:
				var n := segs.get(k) as Node3D
				if n != null and n.visible:
					n.visible = false
					_hidden_vm.append(n)
	elif not up and not _hidden_vm.is_empty():
		for n in _hidden_vm:
			if is_instance_valid(n):
				n.visible = true
		_hidden_vm.clear()


func _start(to: float, time: float) -> void:
	_anim_from = raise
	_anim_to = to
	_anim_len = maxf(time, 0.0)
	_anim_t = 0.0
	if _anim_len == 0.0:
		step(0.0)


func _try_attach() -> void:
	if not is_inside_tree():
		return
	var cam := get_tree().get_first_node_in_group("player_camera") as Camera3D
	if cam == null:
		cam = get_viewport().get_camera_3d()
	if cam != null:
		attach_to_camera(cam)


static func _team_of(p: Node) -> String:
	if p.has_meta("team"):
		return str(p.get_meta("team"))
	if p.is_inside_tree():
		var tm := p.get_tree().get_first_node_in_group("team_manager")
		if tm != null and tm.has_method("team_of"):
			return str(tm.call("team_of", p))
	return ""
