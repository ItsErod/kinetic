extends Node3D
## KINETIC viewmodel arms and carbine: realistic first person arms built in code holding a carbine in front of the camera.
## Idle breathing sway, look sway, walk and sprint bob, sprint pose, ADS, tight snappy recoil (M4 style), reload
## (mag out and in), equip and inspect. Both hands are solved onto markers on the carbine every frame (two-bone arm
## solve), so the support hand stays on the handguard through slide cant, sprint and ADS.
## Wiring: PARTS entry "res://scripts/game/viewmodel_arms.gd" after weapons/gun.gd. Joins group
## "viewmodel_arms". It finds the camera (group "player_camera") and, duck typed, the gun (group "gun"):
##   fire and reload from ammo going down and reloading turning on (empty reload when the mag was empty),
##   aim from gun.aim_amount (or gun.ads), inspect from gun.inspecting (or the "inspect" action),
##   gun.set_procedural_visible(false) to hide the gun's own carbine (else it hides gun.viewmodel),
##   gun node "WeaponSocket" (the grip, chunk c22): when present the carbine sits on it and only the animation
##   layers (sprint, slide cant, reload, equip, inspect) are added, since the gun already moves the socket for
##   aim, sway and kick. Without the socket the carbine hangs off the camera and every layer is its own.
## Everything it hides comes back when this node leaves. Without a gun, call fire(), reload(), equip() and
## inspect() yourself. Numbers live in game/anim_tuning.gd (VM_*).

signal fired
signal reload_started
signal reload_finished
signal mag_out
signal mag_in
signal bolt_released

const AnimTuning = preload("res://scripts/game/anim_tuning.gd")
const FpBody = preload("res://scripts/game/fp_body.gd")
const MeshKit = preload("res://scripts/game/mesh_kit.gd")
const FpArmsModel = preload("res://scripts/game/fp_arms_model.gd")

## Hide the gun's own viewmodel while these arms run.
@export var replace_gun_viewmodel := true
## Read input actions (aim, inspect) in _process.
@export var read_input := true

var camera: Camera3D = null
var gun: Node = null
var player: Node = null
var rig: Node3D            ## the carbine root, camera space
var mag: Node3D            ## magazine, child of rig
var arms: Node3D           ## arm segment meshes, camera space
var muzzle_light: OmniLight3D
## pm06: the generated arms (res://assets/local/models/player/fp_arms.glb) posed on the solve, or null.
var fp_model: Node3D = null
var markers: Dictionary = {}   ## "grip", "handguard", "magwell", "sight", "muzzle" -> Vector3 in rig space
var segments: Dictionary = {}  ## "r_upper", "r_fore", "r_hand", "l_upper", "l_fore", "l_hand" -> MeshInstance3D

var ads := 0.0
var sprint := 0.0
var slide := 0.0
var reload_t := -1.0       ## 0..1 while reloading, -1 otherwise
var equip_t := 1.0         ## 0..1 while equipping
var inspect_t := -1.0      ## 0..1 while inspecting
var reload_time := AnimTuning.VM_RELOAD_TIME
var reload_empty := false
## The gun's WeaponSocket when the gun has one (the carbine rides on it).
var socket: Node3D = null

var _kick_pos := Vector3.ZERO
var _kick_vel := Vector3.ZERO
var _kick_rot := Vector3.ZERO     ## degrees
var _kick_rot_vel := Vector3.ZERO
var _look_sway := Vector2.ZERO    ## degrees (yaw, pitch)
var _last_look := Vector2.ZERO
var _have_look := false
var _time := 0.0
var _bob_phase := 0.0
var _flash := 0.0
var _last_ammo := -1
var _gun_reloading := false
var _mag_out_sent := false
var _mag_in_sent := false
var _bolt_sent := false
var _gun_aims := false
var _hidden_procedural := false
var _applied_fov := 0.0
var _hidden_gun_vm: Node3D = null
var _mats: Dictionary = {}


func _init() -> void:
	add_to_group("viewmodel_arms")
	_build_materials()
	_build_rig()
	_build_arms()
	fp_model = FpArmsModel.attach_to(self)


func _ready() -> void:
	_try_attach()


## Puts the rig and arms under a camera. Called on ready with the player camera; tests can pass their own.
func attach(cam: Camera3D) -> void:
	camera = cam
	if rig.get_parent() != null:
		rig.get_parent().remove_child(rig)
	if arms.get_parent() != null:
		arms.get_parent().remove_child(arms)
	cam.add_child(rig)
	cam.add_child(arms)
	equip()
	step(0.0, {})


func _try_attach() -> void:
	if not is_inside_tree():
		return
	var cam := get_tree().get_first_node_in_group("player_camera") as Camera3D
	if cam != null:
		attach(cam)
	gun = get_tree().get_first_node_in_group("gun")
	player = get_tree().get_first_node_in_group("player")
	if player != null:
		set_team(FpBody.team_of(player))
	if gun != null and "ammo" in gun:
		_last_ammo = int(gun.get("ammo"))


func _process(delta: float) -> void:
	if camera == null or not is_instance_valid(camera):
		camera = null
		_try_attach()
		if camera == null:
			return
	_poll_gun()
	step(delta, gather_inputs())


# --- Public API ---

func fire() -> void:
	inspect_t = -1.0
	# A spring hit by velocity v peaks at v / (w e) when near critical, so this gain makes the VM_KICK_* values the
	# peak offsets.
	var s := lerpf(1.0, AnimTuning.VM_ADS_RECOIL_SCALE, ads) * sqrt(AnimTuning.VM_RECOIL_STIFF) * exp(1.0)
	_kick_vel.z += AnimTuning.VM_KICK_BACK * s
	_kick_rot_vel.x += AnimTuning.VM_KICK_PITCH * s
	_kick_rot_vel.z += randf_range(-AnimTuning.VM_KICK_ROLL, AnimTuning.VM_KICK_ROLL) * s
	_kick_rot_vel.y += randf_range(-AnimTuning.VM_KICK_YAW, AnimTuning.VM_KICK_YAW) * s
	_flash = AnimTuning.VM_FLASH_TIME
	fired.emit()


## Starts a reload. empty adds the bolt release at the end (and VM_EMPTY_RELOAD_EXTRA when no duration is given).
func reload(duration: float = -1.0, empty: bool = false) -> void:
	if reload_t >= 0.0:
		return
	reload_empty = empty
	reload_time = duration if duration > 0.0 else AnimTuning.VM_RELOAD_TIME + (AnimTuning.VM_EMPTY_RELOAD_EXTRA if empty else 0.0)
	reload_t = 0.0
	inspect_t = -1.0
	_mag_out_sent = false
	_mag_in_sent = false
	_bolt_sent = false
	reload_started.emit()


func equip() -> void:
	equip_t = 0.0
	inspect_t = -1.0


func inspect() -> void:
	if reload_t < 0.0 and equip_t >= 1.0:
		inspect_t = 0.0


func is_reloading() -> bool:
	return reload_t >= 0.0


func set_team(team: String) -> void:
	var c := Color(0.75, 0.82, 0.9)
	if team == "red":
		c = Color("#ff2a3a")
	elif team == "blue":
		c = Color("#2a7bff")
	var m: StandardMaterial3D = _mats["strip"]
	m.albedo_color = c
	m.emission = c
	m.emission_energy_multiplier = 3.5


## Inputs from the world: ads, sprint, sliding, speed, look (yaw, pitch in radians), inspect.
func gather_inputs() -> Dictionary:
	var d := {}
	if read_input:
		d["ads"] = InputMap.has_action("aim") and Input.is_action_pressed("aim")
		d["inspect"] = InputMap.has_action("inspect") and Input.is_action_just_pressed("inspect")
	if gun != null and is_instance_valid(gun):
		if "aim_amount" in gun:
			d["ads_amount"] = float(gun.get("aim_amount"))
		elif "ads" in gun:
			d["ads_amount"] = float(gun.get("ads"))
		if "inspecting" in gun and bool(gun.get("inspecting")) and inspect_t < 0.0:
			d["inspect"] = true
	var st := ""
	var fp: Node = get_tree().get_first_node_in_group("fp_body") if is_inside_tree() else null
	if fp != null and fp.get("controller") != null:
		st = str((fp.get("controller") as Node).get("state"))
	if player != null and is_instance_valid(player):
		var v := Vector3.ZERO
		if "velocity" in player:
			v = player.get("velocity")
		d["speed"] = Vector2(v.x, v.z).length()
		var on_floor := bool(player.call("is_on_floor")) if player.has_method("is_on_floor") else true
		if st == "":
			st = "sprint" if on_floor and float(d["speed"]) >= AnimTuning.SPRINT_SPEED_MIN else ""
			for c in player.get_children():
				if "sliding" in c and bool(c.get("sliding")):
					st = "slide"
	d["sprint"] = st == "sprint" or st == "wallrun_left" or st == "wallrun_right"
	d["sliding"] = st == "slide" or st == "slide_kick"
	if camera != null:
		var e := camera.global_basis.get_euler()
		d["look"] = Vector2(e.y, e.x)
	return d


func _poll_gun() -> void:
	if gun == null or not is_instance_valid(gun):
		gun = null
		return
	if socket == null and "viewmodel" in gun:
		var vm = gun.get("viewmodel")
		if vm is Node3D:
			var found := (vm as Node3D).find_child("WeaponSocket", true, false)
			if found is Node3D:
				_use_socket(found as Node3D)
	if replace_gun_viewmodel:
		if gun.has_method("set_procedural_visible"):
			if not _hidden_procedural:
				gun.call("set_procedural_visible", false)
				_hidden_procedural = true
		elif "viewmodel" in gun:
			var vm2 = gun.get("viewmodel")
			if vm2 is Node3D and (vm2 as Node3D).visible:
				(vm2 as Node3D).visible = false
				_hidden_gun_vm = vm2
	if "ammo" in gun:
		var a := int(gun.get("ammo"))
		if _last_ammo >= 0 and a < _last_ammo:
			fire()
		_last_ammo = a
	if "reloading" in gun:
		var r := bool(gun.get("reloading"))
		if r and not _gun_reloading:
			var was_empty := _last_ammo == 0 or ("ammo" in gun and int(gun.get("ammo")) == 0)
			reload(_gun_reload_time(), was_empty)
		if not r and _gun_reloading and reload_t >= 0.0:
			reload_t = maxf(reload_t, 0.9)
		_gun_reloading = r


func _gun_reload_time() -> float:
	var tuning = load("res://scripts/tuning.gd") if ResourceLoader.exists("res://scripts/tuning.gd") else null
	if tuning != null:
		var consts: Dictionary = (tuning as Script).get_script_constant_map()
		if consts.has("GUN_RELOAD"):
			return float(consts["GUN_RELOAD"])
	return AnimTuning.VM_RELOAD_TIME


## Puts the carbine on the gun's WeaponSocket, grip on the socket.
func _use_socket(s: Node3D) -> void:
	socket = s
	if rig.get_parent() != null:
		rig.get_parent().remove_child(rig)
	s.add_child(rig)


# --- Per frame ---

## Advances every layer and places the rig, magazine and arms. Pure enough to drive from tests.
func step(delta: float, inputs: Dictionary) -> void:
	_time += delta
	_gun_aims = inputs.has("ads_amount")
	var want_ads := (bool(inputs.get("ads", false)) or float(inputs.get("ads_amount", 0.0)) > 0.5) and reload_t < 0.0
	var want_sprint := bool(inputs.get("sprint", false)) and not want_ads and reload_t < 0.0
	var want_slide := bool(inputs.get("sliding", false))
	if want_ads or want_sprint:
		inspect_t = -1.0
	if bool(inputs.get("inspect", false)):
		inspect()
	if _gun_aims:
		ads = 0.0 if reload_t >= 0.0 else clampf(float(inputs["ads_amount"]), 0.0, 1.0)
	else:
		ads = move_toward(ads, 1.0 if want_ads else 0.0, delta / AnimTuning.VM_ADS_TIME)
	sprint = move_toward(sprint, 1.0 if want_sprint else 0.0, delta / AnimTuning.VM_SPRINT_BLEND)
	slide = move_toward(slide, 1.0 if want_slide else 0.0, delta / AnimTuning.VM_SLIDE_BLEND)
	if equip_t < 1.0:
		equip_t = minf(equip_t + delta / AnimTuning.VM_EQUIP_TIME, 1.0)
	if inspect_t >= 0.0:
		inspect_t += delta / AnimTuning.VM_INSPECT_TIME
		if inspect_t >= 1.0:
			inspect_t = -1.0
	if reload_t >= 0.0:
		var hold := 0.95 if _gun_reloading else 1.0
		reload_t = minf(reload_t + delta / reload_time, hold)
		if not _mag_out_sent and reload_t >= 0.3:
			_mag_out_sent = true
			mag_out.emit()
		if not _mag_in_sent and reload_t >= 0.8:
			_mag_in_sent = true
			mag_in.emit()
		if reload_empty and not _bolt_sent and reload_t >= AnimTuning.VM_BOLT_SLAP_AT:
			_bolt_sent = true
			bolt_released.emit()
		if reload_t >= 1.0:
			reload_t = -1.0
			reload_finished.emit()
	_step_recoil(delta)
	_step_look(delta, inputs)
	var speed := float(inputs.get("speed", 0.0))
	_bob_phase += delta * (2.0 + speed * 1.1)
	if socket != null and is_instance_valid(socket):
		rig.transform = Transform3D(Basis.IDENTITY, -(markers["grip"] as Vector3)) * layer_transform(speed)
	else:
		rig.transform = rig_transform(speed)
	_place_mag()
	_place_arms()
	_flash = maxf(_flash - delta, 0.0)
	muzzle_light.light_energy = AnimTuning.VM_FLASH_ENERGY if _flash > 0.0 else 0.0
	_apply_fov()


func _step_recoil(delta: float) -> void:
	if delta <= 0.0:
		return
	var k := AnimTuning.VM_RECOIL_STIFF
	var c := AnimTuning.VM_RECOIL_DAMP
	_kick_vel += (-k * _kick_pos - c * _kick_vel) * delta
	_kick_pos += _kick_vel * delta
	_kick_rot_vel += (-k * _kick_rot - c * _kick_rot_vel) * delta
	_kick_rot += _kick_rot_vel * delta


func _step_look(delta: float, inputs: Dictionary) -> void:
	if not inputs.has("look"):
		return
	var look: Vector2 = inputs["look"]
	if _have_look:
		var d := look - _last_look
		d.x = wrapf(d.x, -PI, PI)
		_look_sway += Vector2(-d.x, -d.y) * AnimTuning.VM_LOOK_SWAY * (180.0 / PI) * 0.1
	_last_look = look
	_have_look = true
	_look_sway = _look_sway.limit_length(AnimTuning.VM_LOOK_SWAY_MAX)
	_look_sway = _look_sway.lerp(Vector2.ZERO, clampf(AnimTuning.VM_LOOK_SWAY_RETURN * delta, 0.0, 1.0))


## Rig position for ADS: the sight sits straight ahead of the eye.
func ads_position() -> Vector3:
	return Vector3(0, 0, -AnimTuning.VM_ADS_EYE_DIST) - (markers["sight"] as Vector3)


## Only the animation layers (sprint, slide cant, reload, equip, inspect), for a carbine riding on the gun's socket.
func layer_transform(speed: float = 0.0) -> Transform3D:
	return _compose(speed, false)


## The carbine's camera space transform from every layer.
func rig_transform(speed: float = 0.0) -> Transform3D:
	return _compose(speed, true)


func _compose(speed: float, own_motion: bool) -> Transform3D:
	var sway_scale := lerpf(1.0, AnimTuning.VM_ADS_SWAY_SCALE, ads) if own_motion else 0.0
	var pos := AnimTuning.VM_HIP_POS.lerp(ads_position(), _ease(ads)) if own_motion else Vector3.ZERO
	var rot := Vector3.ZERO
	# Sprint pose and its figure eight bob.
	var sp := _ease(sprint)
	pos += AnimTuning.VM_SPRINT_POS * sp
	rot += AnimTuning.VM_SPRINT_ROT * sp
	pos += Vector3(sin(_bob_phase) * AnimTuning.VM_SPRINT_BOB.x, -absf(cos(_bob_phase)) * AnimTuning.VM_SPRINT_BOB.y, 0) * sp
	# Slide cant.
	var sl := _ease(slide)
	rot.z += AnimTuning.VM_SLIDE_ROLL * sl
	pos.y -= AnimTuning.VM_SLIDE_DROP * sl
	# Breathing and walk bob.
	pos += Vector3(sin(_time * AnimTuning.VM_BREATH_RATE) * AnimTuning.VM_BREATH.x,
		sin(_time * AnimTuning.VM_BREATH_RATE * 2.0) * AnimTuning.VM_BREATH.y, 0) * sway_scale
	var bob := minf(speed * AnimTuning.VM_WALK_BOB, AnimTuning.VM_WALK_BOB_MAX) * (1.0 - sp) * (1.0 - sl)
	pos += Vector3(sin(_bob_phase) * bob, -absf(sin(_bob_phase)) * bob, 0) * sway_scale
	# Look sway.
	rot += Vector3(_look_sway.y, _look_sway.x, _look_sway.x * 0.5) * sway_scale
	# Recoil.
	if own_motion:
		pos += _kick_pos
		rot += _kick_rot
	# Reload tilt and the small jolt when the new magazine seats.
	if reload_t >= 0.0:
		var tilt := _bell(reload_t, 0.0, 0.16, 0.84, 1.0)
		rot += AnimTuning.VM_RELOAD_TILT * tilt
		pos += Vector3(-0.02, -0.02, 0.03) * tilt
		var seat := _bell(reload_t, 0.78, 0.8, 0.8, 0.86)
		pos.y += 0.012 * seat
		if reload_empty:
			var slap := _bell(reload_t, AnimTuning.VM_BOLT_SLAP_AT, AnimTuning.VM_BOLT_SLAP_AT + 0.01,
				AnimTuning.VM_BOLT_SLAP_AT + 0.01, AnimTuning.VM_BOLT_SLAP_AT + 0.05)
			pos.z += 0.01 * slap
			rot.z -= 3.0 * slap
	# Equip raises from below.
	var e := 1.0 - _ease(equip_t)
	pos.y -= AnimTuning.VM_EQUIP_DROP * e
	rot.x += AnimTuning.VM_EQUIP_PITCH * e
	# Inspect turns the carbine to show its side.
	if inspect_t >= 0.0:
		var ins := _bell(inspect_t, 0.0, 0.25, 0.75, 1.0)
		rot += AnimTuning.VM_INSPECT_ROT * ins
		pos += AnimTuning.VM_INSPECT_POS * ins
	var b := Basis.from_euler(rot * (PI / 180.0))
	return Transform3D(b, pos)


func _place_mag() -> void:
	var home := Vector3(0, -0.1, -0.13)
	var off := 0.0
	var show := true
	if reload_t >= 0.0:
		var t := reload_t
		if t < 0.18:
			off = 0.0
		elif t < 0.35:
			off = -0.2 * (t - 0.18) / 0.17
		elif t < 0.45:
			off = -0.2 - 0.3 * (t - 0.35) / 0.1
		elif t < 0.6:
			off = -0.5
			show = t < 0.47
		elif t < 0.78:
			off = -0.3 + 0.3 * (t - 0.6) / 0.18
		else:
			off = 0.0
	mag.position = home + Vector3(0, off, 0)
	mag.visible = show or reload_t < 0.0 or reload_t >= 0.6


## Where the left hand goes (rig space) for the reload phase, or the handguard.
func left_hand_target() -> Vector3:
	var hg: Vector3 = markers["handguard"]
	if reload_t < 0.0:
		return hg
	var t := reload_t
	var mag_grip := mag.position + Vector3(0, -0.06, 0.0)
	if t < 0.18:
		return hg.lerp(mag_grip, t / 0.18)
	if t < 0.45:
		return mag_grip
	if t < 0.6:
		return mag_grip.lerp(Vector3(-0.06, -0.55, 0.05), (t - 0.45) / 0.15)
	if t < 0.84:
		return mag_grip
	if reload_empty:
		# Empty reload: the hand slaps the bolt catch on the left of the receiver, then returns.
		var catch := Vector3(-0.04, 0.01, -0.06)
		var at := AnimTuning.VM_BOLT_SLAP_AT
		if t < at:
			return mag_grip.lerp(catch, (t - 0.84) / maxf(at - 0.84, 0.001))
		return catch.lerp(hg, clampf((t - at) / maxf(1.0 - at, 0.001), 0.0, 1.0))
	return mag_grip.lerp(hg, (t - 0.84) / 0.16)


## The carbine's transform in camera space (it may ride on the gun's socket).
func rig_in_camera() -> Transform3D:
	if rig.get_parent() == camera or camera == null or not rig.is_inside_tree():
		return rig.transform
	return camera.global_transform.affine_inverse() * rig.global_transform


func _place_arms() -> void:
	var rt := rig_in_camera()
	var grip: Vector3 = rt * (markers["grip"] as Vector3)
	var lh: Vector3 = rt * left_hand_target()
	var follow := (rt.origin - AnimTuning.VM_HIP_POS) * AnimTuning.VM_SHOULDER_FOLLOW
	_solve_arm("r", AnimTuning.VM_SHOULDER_R + follow, grip, AnimTuning.VM_POLE_R, rt.basis)
	_solve_arm("l", AnimTuning.VM_SHOULDER_L + follow, lh, AnimTuning.VM_POLE_L, rt.basis)


## Two-bone solve: returns [elbow, hand] for a shoulder, a target and a pole direction.
static func solve_two_bone(shoulder: Vector3, target: Vector3, pole: Vector3, a: float, b: float) -> Array:
	var to := target - shoulder
	var d := clampf(to.length(), 0.01, a + b - 0.0001)
	var dir := to.normalized() if to.length() > 0.0001 else Vector3.FORWARD
	var cos_a := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var sin_a := sqrt(1.0 - cos_a * cos_a)
	var n := pole - dir * pole.dot(dir)
	if n.length() < 0.0001:
		n = Vector3.DOWN - dir * Vector3.DOWN.dot(dir)
	n = n.normalized()
	var elbow := shoulder + dir * (a * cos_a) + n * (a * sin_a)
	var hand := shoulder + dir * d
	return [elbow, hand]


func _solve_arm(side: String, shoulder: Vector3, target: Vector3, pole: Vector3, hand_basis: Basis) -> void:
	var reach := AnimTuning.VM_UPPER_LEN + AnimTuning.VM_FORE_LEN - 0.002
	if shoulder.distance_to(target) > reach:
		shoulder = target + (shoulder - target).normalized() * reach
	var r := solve_two_bone(shoulder, target, pole.normalized(), AnimTuning.VM_UPPER_LEN, AnimTuning.VM_FORE_LEN)
	var elbow: Vector3 = r[0]
	var hand: Vector3 = r[1]
	_place_segment(segments[side + "_upper"], shoulder, elbow)
	_place_segment(segments[side + "_fore"], elbow, hand)
	var hm: MeshInstance3D = segments[side + "_hand"]
	hm.transform = Transform3D(hand_basis, hand)


static func _place_segment(mi: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var dir := b - a
	var length := dir.length()
	if length < 0.0001:
		return
	var up := Vector3.UP if absf(dir.normalized().dot(Vector3.UP)) < 0.95 else Vector3.BACK
	var basis := Basis.looking_at(dir, up)
	mi.transform = Transform3D(basis.scaled_local(Vector3(1, 1, length)), (a + b) * 0.5)


func _apply_fov() -> void:
	if camera == null:
		return
	var want := 0.0 if _gun_aims else AnimTuning.VM_ADS_FOV * _ease(ads)
	camera.fov += want - _applied_fov
	_applied_fov = want


static func _ease(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)


## 0 before a, rises to 1 by b, holds to c, falls to 0 by d.
static func _bell(t: float, a: float, b: float, c: float, d: float) -> float:
	if t <= a or t >= d:
		return 0.0
	if t < b:
		return _ease((t - a) / maxf(b - a, 0.0001))
	if t <= c:
		return 1.0
	return 1.0 - _ease((t - c) / maxf(d - c, 0.0001))


# --- Building ---

func _build_materials() -> void:
	var dot := MeshKit.pbr("emissive", Color(1.0, 0.25, 0.2))
	dot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dot.emission = Color(1.0, 0.25, 0.2)
	_mats = {
		"metal": MeshKit.pbr("gunmetal", Color(0.34, 0.35, 0.36)),
		"polymer": MeshKit.pbr("polymer", Color(0.30, 0.30, 0.29)),
		"tan": MeshKit.pbr("polymer", Color(0.36, 0.33, 0.27)),
		"sleeve": MeshKit.pbr("fabric", Color(0.24, 0.25, 0.25)),
		"glove": MeshKit.pbr("rubber", Color(0.07, 0.07, 0.075)),
		"guard": MeshKit.pbr("painted", Color(0.6, 0.61, 0.6)),
		"strip": MeshKit.pbr("emissive"),
		"dot": dot,
		"glass": MeshKit.pbr("glass"),
	}
	set_team("")


## Wraps a mesh in a MeshInstance3D under parent (no shadows: the viewmodel sits in front of the camera).
func _mesh_node(parent: Node3D, mesh: Mesh, pos: Vector3, mat: String, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mats[mat]
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## A box with beveled edges (clean forms that catch the light). radius < 0 picks one from the size.
func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: String, rot_deg := Vector3.ZERO, radius := -1.0) -> MeshInstance3D:
	var r := radius if radius >= 0.0 else minf(0.006, minf(size.x, minf(size.y, size.z)) * 0.22)
	var st := MeshKit.begin()
	MeshKit.rounded_box(st, Transform3D(), size, r, 2 if r > 0.003 else 1)
	return _mesh_node(parent, MeshKit.finish(st), pos, mat, rot_deg)


## A round part along the rig's Z axis (barrel, tubes): profile entries are (z offset, radius), front first.
func _round_z(parent: Node3D, profile: Array, pos: Vector3, mat: String, sides: int = 16) -> MeshInstance3D:
	var prof: Array = []
	for e in profile:
		var v: Vector2 = e
		prof.append(Vector3(-v.x, v.y, v.y))
	var st := MeshKit.begin()
	MeshKit.lathe(st, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO), prof, sides)
	return _mesh_node(parent, MeshKit.finish(st), pos, mat)


func _build_rig() -> void:
	rig = Node3D.new()
	rig.name = "ViewmodelCarbine"
	# Upper and lower receiver, a flat top rail with cross slots, forward assist and the ejection port cover.
	_box(rig, Vector3(0.056, 0.05, 0.28), Vector3(0, 0.04, -0.07), "metal", Vector3.ZERO, 0.006)
	_box(rig, Vector3(0.052, 0.05, 0.2), Vector3(0, -0.005, -0.04), "metal", Vector3.ZERO, 0.007)
	_box(rig, Vector3(0.03, 0.01, 0.29), Vector3(0, 0.07, -0.075), "metal", Vector3.ZERO, 0.002)
	for i in 14:
		_box(rig, Vector3(0.032, 0.006, 0.008), Vector3(0, 0.078, -0.21 + i * 0.02), "metal", Vector3.ZERO, 0.0015)
	_box(rig, Vector3(0.004, 0.026, 0.06), Vector3(0.03, 0.038, -0.06), "polymer", Vector3.ZERO, 0.0015)
	_round_z(rig, [Vector2(-0.02, 0.0), Vector2(-0.02, 0.008), Vector2(0.02, 0.008), Vector2(0.02, 0.0)],
		Vector3(0.032, 0.025, 0.03), "metal", 10)
	_box(rig, Vector3(0.014, 0.012, 0.03), Vector3(0, 0.055, 0.08), "metal")          # charging handle
	_box(rig, Vector3(0.012, 0.035, 0.06), Vector3(0.033, 0.02, -0.02), "metal")      # magwell side plate
	# Handguard: octagonal free float tube with a top rail, the team strip running down its side.
	var hg := MeshKit.begin()
	MeshKit.lathe(hg, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).rotated(Vector3.FORWARD, PI / 8.0), Vector3.ZERO),
		[Vector3(0.13, 0, 0), Vector3(0.13, 0.035, 0.035), Vector3(-0.13, 0.035, 0.035), Vector3(-0.13, 0, 0)], 8)
	_mesh_node(rig, MeshKit.finish(hg), Vector3(0, 0.03, -0.33), "polymer")
	_box(rig, Vector3(0.022, 0.008, 0.25), Vector3(0, 0.066, -0.33), "metal", Vector3.ZERO, 0.002)
	for i in 4:
		_box(rig, Vector3(0.004, 0.01, 0.03), Vector3(-0.035, 0.03, -0.25 - i * 0.05), "metal", Vector3.ZERO, 0.0015)
	_box(rig, Vector3(0.002, 0.012, 0.2), Vector3(0.036, 0.03, -0.33), "strip", Vector3.ZERO, 0.0)
	# Barrel, gas block and a muzzle brake.
	_round_z(rig, [Vector2(-0.6, 0.0), Vector2(-0.6, 0.0105), Vector2(-0.45, 0.0105), Vector2(-0.45, 0.0)],
		Vector3(0, 0.03, 0), "metal", 14)
	_box(rig, Vector3(0.03, 0.03, 0.03), Vector3(0, 0.035, -0.48), "metal")
	_round_z(rig, [Vector2(-0.065, 0.0), Vector2(-0.065, 0.014), Vector2(-0.05, 0.017), Vector2(0.03, 0.017),
		Vector2(0.035, 0.012), Vector2(0.035, 0.0)], Vector3(0, 0.03, -0.6), "metal", 16)
	for i in 3:
		_box(rig, Vector3(0.036, 0.006, 0.01), Vector3(0, 0.03, -0.61 - i * 0.018), "polymer", Vector3.ZERO, 0.001)
	# Buffer tube, stock, pistol grip, trigger guard and trigger.
	_round_z(rig, [Vector2(-0.08, 0.0), Vector2(-0.08, 0.016), Vector2(0.08, 0.016), Vector2(0.08, 0.0)],
		Vector3(0, 0.035, 0.15), "metal", 14)
	_box(rig, Vector3(0.046, 0.08, 0.16), Vector3(0, 0.012, 0.24), "polymer", Vector3(4, 0, 0), 0.012)
	_box(rig, Vector3(0.05, 0.1, 0.018), Vector3(0, 0.0, 0.325), "glove", Vector3.ZERO, 0.006)
	_box(rig, Vector3(0.032, 0.1, 0.042), Vector3(0, -0.065, 0.05), "polymer", Vector3(-16, 0, 0), 0.01)
	_box(rig, Vector3(0.008, 0.008, 0.07), Vector3(0, -0.045, -0.005), "metal", Vector3.ZERO, 0.002)
	_box(rig, Vector3(0.005, 0.022, 0.006), Vector3(0, -0.035, 0.0), "metal", Vector3(-10, 0, 0), 0.0015)
	# Holo sight: base, hood frame, glass and the red dot.
	_box(rig, Vector3(0.04, 0.014, 0.075), Vector3(0, 0.084, -0.08), "metal", Vector3.ZERO, 0.004)
	_box(rig, Vector3(0.006, 0.042, 0.06), Vector3(-0.019, 0.104, -0.09), "metal", Vector3.ZERO, 0.002)
	_box(rig, Vector3(0.006, 0.042, 0.06), Vector3(0.019, 0.104, -0.09), "metal", Vector3.ZERO, 0.002)
	_box(rig, Vector3(0.044, 0.006, 0.06), Vector3(0, 0.127, -0.09), "metal", Vector3.ZERO, 0.002)
	_box(rig, Vector3(0.032, 0.03, 0.004), Vector3(0, 0.104, -0.1), "glass", Vector3.ZERO, 0.0)
	_box(rig, Vector3(0.003, 0.003, 0.002), Vector3(0, 0.104, -0.102), "dot", Vector3.ZERO, 0.0)
	# Magazine: a curved polymer mag built from three tilted sections.
	mag = Node3D.new()
	mag.name = "Mag"
	rig.add_child(mag)
	for i in 3:
		var tilt := 6.0 + i * 7.0
		_box(mag, Vector3(0.03, 0.058, 0.066), Vector3(0, 0.05 - i * 0.052, -0.004 - i * i * 0.004), "tan",
			Vector3(tilt, 0, 0), 0.006)
	_box(mag, Vector3(0.034, 0.014, 0.074), Vector3(0, -0.11, -0.024), "polymer", Vector3(26, 0, 0), 0.005)
	muzzle_light = OmniLight3D.new()
	muzzle_light.name = "MuzzleFlash"
	muzzle_light.position = Vector3(0, 0.03, -0.68)
	muzzle_light.light_color = Color(1.0, 0.62, 0.25)
	muzzle_light.light_energy = 0.0
	muzzle_light.omni_range = 4.0
	rig.add_child(muzzle_light)
	markers = {
		"grip": Vector3(0, -0.06, 0.06),
		"handguard": Vector3(0, -0.02, -0.33),
		"magwell": Vector3(0, -0.04, -0.13),
		"sight": Vector3(0, 0.104, -0.1),
		"muzzle": Vector3(0, 0.03, -0.66),
	}
	rig.position = AnimTuning.VM_HIP_POS


## A unit length limb segment along Z (scaled to length each frame by _place_segment). r_near is at the joint the
## segment starts from (+Z end), r_far at the end it reaches (-Z end).
func _limb(parent: Node3D, r_near: Vector2, r_mid: Vector2, r_far: Vector2, mat: String) -> MeshInstance3D:
	var st := MeshKit.begin()
	MeshKit.lathe(st, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO), [Vector3(0.56, 0, 0),
		Vector3(0.5, r_far.x, r_far.y), Vector3(0.0, r_mid.x, r_mid.y), Vector3(-0.5, r_near.x, r_near.y),
		Vector3(-0.56, 0, 0)], 16)
	return _mesh_node(parent, MeshKit.finish(st), Vector3.ZERO, mat)


func _build_arms() -> void:
	arms = Node3D.new()
	arms.name = "ViewmodelArms"
	for side in ["r", "l"]:
		var sx := 1.0 if side == "r" else -1.0
		# Segments are unit length on Z, scaled to length each frame.
		segments[side + "_upper"] = _limb(arms, Vector2(0.056, 0.058), Vector2(0.054, 0.056), Vector2(0.046, 0.05), "sleeve")
		var fore := _limb(arms, Vector2(0.045, 0.048), Vector2(0.046, 0.05), Vector2(0.034, 0.036), "sleeve")
		segments[side + "_fore"] = fore
		# Forearm guard plate with the team strip, and a glove cuff at the wrist.
		var gst := MeshKit.begin()
		MeshKit.lathe(gst, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0, 0.02)), [Vector3(0.2, 0.05, 0.053),
			Vector3(0.18, 0.056, 0.06), Vector3(-0.18, 0.058, 0.062), Vector3(-0.2, 0.052, 0.055)], 12, 2.2, PI - 1.1)
		_mesh_node(fore, MeshKit.finish(gst), Vector3.ZERO, "guard")
		_box(fore, Vector3(0.004, 0.01, 0.3), Vector3(sx * 0.052, 0.03, 0.02), "strip", Vector3.ZERO, 0.0)
		_box(fore, Vector3(0.076, 0.076, 0.1), Vector3(0, 0, -0.44), "glove", Vector3.ZERO, 0.02)
		# Glove: palm, fingers wrapped over the top, knuckle pad and thumb.
		var hand := _box(arms, Vector3(0.052, 0.08, 0.095), Vector3.ZERO, "glove", Vector3.ZERO, 0.016)
		_box(hand, Vector3(0.05, 0.03, 0.072), Vector3(0, 0.045, -0.022), "glove", Vector3(8, 0, 0), 0.012)
		_box(hand, Vector3(0.04, 0.012, 0.05), Vector3(0, 0.062, -0.02), "polymer", Vector3(8, 0, 0), 0.005)
		_box(hand, Vector3(0.022, 0.022, 0.06), Vector3(-sx * 0.028, 0.02, -0.035), "glove", Vector3(0, -sx * 18.0, 0), 0.009)
		segments[side + "_hand"] = hand


func _exit_tree() -> void:
	if camera != null and is_instance_valid(camera):
		camera.fov -= _applied_fov
	_applied_fov = 0.0
	if _hidden_gun_vm != null and is_instance_valid(_hidden_gun_vm):
		_hidden_gun_vm.visible = true
	_hidden_gun_vm = null
	if _hidden_procedural and gun != null and is_instance_valid(gun):
		gun.call("set_procedural_visible", true)
	_hidden_procedural = false
	socket = null
	if rig != null and is_instance_valid(rig) and rig.get_parent() != null:
		rig.get_parent().remove_child(rig)
	if arms != null and is_instance_valid(arms) and arms.get_parent() != null:
		arms.get_parent().remove_child(arms)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for n in [rig, arms]:
			if n != null and is_instance_valid(n) and n.get_parent() == null:
				n.free()
