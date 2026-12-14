extends Node3D
## Carbine: hitscan fire, magazine and reload, patterned camera recoil, ADS,
## muzzle flash, tracers, impact decals and sparks, procedural reload animation.

const Tuning = preload("res://scripts/tuning.gd")

const VIEW_BASE := Vector3(0.22, -0.2, -0.45)
const BARREL_TIP := Vector3(0.0, 0.02, -0.47)
const MAG_BASE := Vector3(0.0, -0.11, -0.06)
const GRIP_POS := Vector3(0.0, -0.07, 0.1)

# Fallbacks used when tuning.gd does not define these yet.
const DEFAULT_ADS_TIME := 0.16
const DEFAULT_INSPECT_TIME := 2.4
const INSPECT_ROLL_DEG := 40.0
const INSPECT_LIFT := Vector3(-0.04, 0.06, 0.03)
const INSPECT_IN_TIME := 0.35
const INSPECT_OUT_TIME := 0.4
const INSPECT_CANCEL_TIME := 0.12

const WEAPON_PROFILES_PATH := "res://scripts/data/weapon_profiles.gd"
const WEAPON_STATS_PATH := "res://scripts/data/weapon_stats.gd"

signal weapon_fired(shooter)
signal reload_started(shooter)
signal reload_finished(shooter)
signal inspect_started(shooter)
## Hit confirm (also a game_events signal): a shot hit a damageable target.
signal shot_hit(shooter, target, headshot)
## Trigger pulled on an empty mag (dry fire click hook).
signal dry_fired(shooter)
## Emitted once per mag when the ammo count reaches the low ammo mark.
signal ammo_low(shooter, ammo_left)
## Empty reloads end with a bolt release.
signal bolt_released(shooter)

var camera: Camera3D
var player: Node
var disabled := false

var viewmodel := Node3D.new()
var procedural_carbine := Node3D.new()
var weapon_socket := Node3D.new()
var muzzle_marker := Marker3D.new()
var _procedural_visible := true
var muzzle_light := OmniLight3D.new()
var muzzle_quad := MeshInstance3D.new()
var magazine: MeshInstance3D
var flash_time := 0.0

var ammo := Tuning.GUN_MAG
var reloading := false
var cooldown := 0.0

var recoil_pitch := 0.0
var recoil_yaw := 0.0
var kick_pos := Vector3.ZERO
var kick_vel := Vector3.ZERO
var shot_index := 0
var since_shot := 999.0

var sway := Vector2.ZERO
var last_look := Vector2.ZERO
var have_last_look := false

# ADS blend 0..1 and the fov multiplier applied only while the frame is drawn,
# so the player's own fov logic never sees the ADS change.
var ads := 0.0
var _fov_raw := 0.0
var _fov_applied := false

# Public animation hooks: aim_amount is a 0..1 ADS blend smoothed over ADS_TIME,
# inspecting is true while the weapon inspect plays.
var aim_amount := 0.0
var inspecting := false
var inspect_pos := Vector3.ZERO
var inspect_rot := Vector3.ZERO
var _inspect_left := 0.0
var _inspect_tween: Tween
var _ads_time := DEFAULT_ADS_TIME
var _inspect_time := DEFAULT_INSPECT_TIME

# Carbine M4 stats, resolved in _ready from the M5 data files or tuning.gd.
var rpm: float = Tuning.GUN_RPM
var mag_size: int = Tuning.GUN_MAG
var damage: float = Tuning.GUN_DAMAGE
var headshot_mult: float = Tuning.GUN_HEADSHOT_MULT
var reload_tactical: float = Tuning.GUN_RELOAD
var reload_empty: float = Tuning.GUN_RELOAD_EMPTY
var ads_fov_mult: float = Tuning.ADS_FOV_MULT
var hip_spread_deg: float = Tuning.HIP_SPREAD_DEG
var ads_spread_deg: float = Tuning.ADS_SPREAD_DEG
## Length of the reload in progress (tactical or empty), for HUD rings.
var reload_duration: float = Tuning.GUN_RELOAD

# Feel state
var _bloom_peak := 0.0
var _fov_punch := 0.0
var _low_ammo_sent := false
var sprint_amount := 0.0
var _land_pos := 0.0
var _land_vel := 0.0
var _landed_source: Object

# Procedural reload pose (tweened).
var reload_pos := Vector3.ZERO
var reload_rot := Vector3.ZERO
var _reload_tween: Tween

# Impact decals (ring pool) and shared effect resources.
var _decals: Array = []
var _decal_next := 0
var _decal_mesh: QuadMesh
var _decal_mat: StandardMaterial3D
var _spark_process: ParticleProcessMaterial
var _spark_mesh: BoxMesh


func _ready() -> void:
	add_to_group("gun")
	add_to_group("game_events")
	var consts: Dictionary = (Tuning as Script).get_script_constant_map()
	_ads_time = maxf(float(consts.get("ADS_TIME", DEFAULT_ADS_TIME)), 0.001)
	_inspect_time = maxf(float(consts.get("INSPECT_TIME", DEFAULT_INSPECT_TIME)), 0.1)
	_load_carbine_stats()
	ammo = mag_size
	camera = get_tree().get_first_node_in_group("player_camera") as Camera3D
	player = get_tree().get_first_node_in_group("player")
	if camera == null:
		disabled = true
		return
	_build_viewmodel()
	_build_effect_resources()
	camera.add_child.call_deferred(viewmodel)
	RenderingServer.frame_pre_draw.connect(_on_pre_draw)
	RenderingServer.frame_post_draw.connect(_on_post_draw)


## Carbine numbers: weapon_profiles.gd "carbine" first, then weapon_stats.gd for anything the
## profile lacks, else the tuning.gd "Carbine M4" values already in the vars.
func _load_carbine_stats() -> void:
	var prof: Dictionary = {}
	if ResourceLoader.exists(WEAPON_PROFILES_PATH):
		var scr = load(WEAPON_PROFILES_PATH)
		if scr is Script:
			var cm: Dictionary = (scr as Script).get_script_constant_map()
			var all = cm.get("PROFILES", {})
			if all is Dictionary and (all as Dictionary).get("carbine") is Dictionary:
				prof = all["carbine"]
	var ws: Object = null
	if ResourceLoader.exists(WEAPON_STATS_PATH):
		var wscr = load(WEAPON_STATS_PATH)
		if wscr is Script and (wscr as Script).can_instantiate():
			ws = (wscr as Script).new()
			if ws != null and ws.has_method("validate") and not (ws.call("validate") as Array).is_empty():
				ws = null
	rpm = _stat(prof, "rpm", ws, "", rpm)
	mag_size = int(_stat(prof, "magazine_size", ws, "", float(mag_size)))
	damage = _stat(prof, "damage", ws, "", damage)
	headshot_mult = _stat(prof, "headshot_multiplier", ws, "headshot_mult", headshot_mult)
	reload_tactical = _stat(prof, "reload_tactical", ws, "", reload_tactical)
	reload_empty = _stat(prof, "reload_empty", ws, "", reload_empty)
	_ads_time = maxf(_stat(prof, "ads_time", ws, "", _ads_time), 0.001)
	ads_fov_mult = _stat(prof, "ads_fov_multiplier", ws, "", ads_fov_mult)
	hip_spread_deg = _stat(prof, "hip_spread", ws, "", hip_spread_deg)
	ads_spread_deg = _stat(prof, "ads_spread", ws, "", ads_spread_deg)
	rpm = maxf(rpm, 1.0)
	mag_size = maxi(mag_size, 1)
	reload_tactical = maxf(reload_tactical, 0.1)
	reload_empty = maxf(reload_empty, reload_tactical)
	reload_duration = reload_tactical


## One stat: profile key, then a WeaponStats property (only for keys whose defaults are not the
## older generic carbine, so the M4 targets in tuning.gd are not overridden), then the fallback.
func _stat(prof: Dictionary, key: String, ws: Object, ws_key: String, fallback: float) -> float:
	var v = prof.get(key)
	if v is float or v is int:
		return float(v)
	if ws != null and ws_key != "" and ws_key in ws:
		var w = ws.get(ws_key)
		if w is float or w is int:
			return float(w)
	return fallback


func _exit_tree() -> void:
	_on_post_draw()
	if RenderingServer.frame_pre_draw.is_connected(_on_pre_draw):
		RenderingServer.frame_pre_draw.disconnect(_on_pre_draw)
	if RenderingServer.frame_post_draw.is_connected(_on_post_draw):
		RenderingServer.frame_post_draw.disconnect(_on_post_draw)


func _build_viewmodel() -> void:
	viewmodel.name = "Viewmodel"
	viewmodel.position = VIEW_BASE

	procedural_carbine.name = "ProceduralCarbine"
	viewmodel.add_child(procedural_carbine)
	weapon_socket.name = "WeaponSocket"
	weapon_socket.position = GRIP_POS
	viewmodel.add_child(weapon_socket)
	muzzle_marker.name = "Muzzle"
	muzzle_marker.position = BARREL_TIP
	viewmodel.add_child(muzzle_marker)

	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.12, 0.12, 0.13)
	metal.roughness = 0.5
	metal.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	var strip := StandardMaterial3D.new()
	strip.albedo_color = Color(1, 0.15, 0.1)
	strip.emission_enabled = true
	strip.emission = Color(1, 0.15, 0.1)
	strip.emission_energy_multiplier = 3.0

	_add_piece(Vector3(0.07, 0.1, 0.42), Vector3(0.0, 0.0, 0.0), metal)       # receiver
	_add_piece(Vector3(0.03, 0.03, 0.25), Vector3(0.0, 0.02, -0.335), metal)  # barrel
	magazine = _add_piece(Vector3(0.05, 0.14, 0.07), MAG_BASE, metal)        # magazine
	_add_piece(Vector3(0.06, 0.08, 0.16), Vector3(0.0, -0.02, 0.29), metal)   # stock
	_add_piece(Vector3(0.072, 0.012, 0.3), Vector3(0.0, 0.03, -0.02), strip)  # emissive strip

	muzzle_light.name = "MuzzleFlash"
	muzzle_light.position = BARREL_TIP
	muzzle_light.light_color = Tuning.MUZZLE_FLASH_COLOR
	muzzle_light.light_energy = 0.0
	muzzle_light.omni_range = Tuning.MUZZLE_FLASH_RANGE
	muzzle_light.shadow_enabled = false
	viewmodel.add_child(muzzle_light)

	var qm := QuadMesh.new()
	qm.size = Vector2(Tuning.MUZZLE_QUAD_SIZE, Tuning.MUZZLE_QUAD_SIZE)
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fm.albedo_color = Tuning.MUZZLE_FLASH_COLOR
	fm.emission_enabled = true
	fm.emission = Tuning.MUZZLE_FLASH_COLOR
	fm.emission_energy_multiplier = Tuning.MUZZLE_QUAD_EMISSION
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	muzzle_quad.name = "MuzzleQuad"
	muzzle_quad.mesh = qm
	muzzle_quad.material_override = fm
	muzzle_quad.position = BARREL_TIP
	muzzle_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	muzzle_quad.visible = false
	viewmodel.add_child(muzzle_quad)


func _add_piece(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	procedural_carbine.add_child(mi)
	return mi


## Hide or show the built-in carbine meshes and muzzle flash pieces, so an
## external arms and weapon model can replace them. Recoil still drives viewmodel.
func set_procedural_visible(on: bool) -> void:
	_procedural_visible = on
	procedural_carbine.visible = on
	muzzle_light.visible = on
	if not on:
		muzzle_quad.visible = false
	elif flash_time > 0.0:
		muzzle_quad.visible = true


## Marker3D at the barrel tip (child of the viewmodel).
func get_muzzle_marker() -> Node3D:
	return muzzle_marker


func _get_shooter() -> Node:
	if player != null and is_instance_valid(player):
		return player
	if is_inside_tree():
		player = get_tree().get_first_node_in_group("player")
	return player


func _build_effect_resources() -> void:
	_decal_mesh = QuadMesh.new()
	_decal_mesh.size = Vector2(Tuning.DECAL_SIZE, Tuning.DECAL_SIZE)
	_decal_mat = StandardMaterial3D.new()
	_decal_mat.albedo_color = Tuning.DECAL_COLOR
	_decal_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_decal_mat.roughness = 1.0
	_decal_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	_spark_process = ParticleProcessMaterial.new()
	_spark_process.direction = Vector3(0.0, 0.0, 1.0)
	_spark_process.spread = Tuning.SPARK_SPREAD_DEG
	_spark_process.initial_velocity_min = Tuning.SPARK_SPEED_MIN
	_spark_process.initial_velocity_max = Tuning.SPARK_SPEED_MAX
	_spark_process.gravity = Vector3(0.0, -Tuning.SPARK_GRAVITY, 0.0)

	_spark_mesh = BoxMesh.new()
	_spark_mesh.size = Vector3(Tuning.SPARK_SIZE, Tuning.SPARK_SIZE, Tuning.SPARK_SIZE)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Tuning.SPARK_COLOR
	sm.emission_enabled = true
	sm.emission = Tuning.SPARK_COLOR
	sm.emission_energy_multiplier = Tuning.SPARK_EMISSION
	_spark_mesh.material = sm


func _process(delta: float) -> void:
	if disabled or camera == null or not is_instance_valid(camera):
		return

	# Cooldown keeps its remainder while the trigger is held so the cadence matches rpm.
	cooldown -= delta
	since_shot += delta
	_connect_landed()

	if Input.is_action_just_pressed("reload"):
		_start_reload()

	var firing := Input.is_action_pressed("fire")
	if firing and cooldown <= 0.0 and ammo > 0 and not reloading:
		_fire()
	elif ammo <= 0 and not reloading and Input.is_action_just_pressed("fire"):
		dry_fired.emit(_get_shooter())
	if not firing or ammo <= 0 or reloading:
		cooldown = maxf(cooldown, 0.0)

	# ADS blend: aim_amount ramps linearly over the ADS time, ads is its eased curve.
	var ads_target := 0.0
	if Input.is_action_pressed("aim") and not reloading:
		ads_target = 1.0
	aim_amount = move_toward(aim_amount, ads_target, delta / _ads_time)
	ads = smoothstep(0.0, 1.0, aim_amount)

	# Shot fov punch returns linearly
	_fov_punch = move_toward(_fov_punch, 0.0, Tuning.SHOT_FOV_PUNCH_DEG * delta / maxf(Tuning.SHOT_FOV_RETURN, 0.001))

	# Sprint pose: lowered and tilted while fast on the ground and not aiming
	var sprint_target := 0.0
	var p := _get_shooter()
	if p != null and p.has_method("horizontal_speed") and not reloading and ads_target <= 0.0 and not firing:
		if float(p.call("horizontal_speed")) > Tuning.GUN_SPRINT_POSE_SPEED:
			if not (p is CharacterBody3D) or (p as CharacterBody3D).is_on_floor():
				sprint_target = 1.0
	sprint_amount = move_toward(sprint_amount, sprint_target, Tuning.GUN_SPRINT_POSE_RATE * delta)
	var sprint_k := smoothstep(0.0, 1.0, sprint_amount)

	# Landing weight spring
	var land_acc := -Tuning.GUN_LAND_DIP_STIFFNESS * _land_pos - Tuning.GUN_LAND_DIP_DAMPING * _land_vel
	_land_vel += land_acc * delta
	_land_pos += _land_vel * delta

	# Weapon inspect
	if InputMap.has_action("inspect") and Input.is_action_just_pressed("inspect"):
		_start_inspect()
	if inspecting:
		_inspect_left -= delta
		if _inspect_left <= 0.0:
			inspecting = false

	# Muzzle flash
	if flash_time > 0.0:
		flash_time -= delta
		if flash_time <= 0.0:
			muzzle_light.light_energy = 0.0
			muzzle_quad.visible = false

	# Camera recoil (camera is a child of the head, so this adds to aim), spring return
	camera.rotation.x = recoil_pitch
	camera.rotation.y = recoil_yaw
	var ret: float = clamp(Tuning.RECOIL_RETURN * delta, 0.0, 1.0)
	recoil_pitch = lerp(recoil_pitch, 0.0, ret)
	recoil_yaw = lerp(recoil_yaw, 0.0, ret)

	# Viewmodel kick spring-damper
	var accel := -Tuning.VIEW_KICK_STIFFNESS * kick_pos - Tuning.VIEW_KICK_DAMPING * kick_vel
	kick_vel += accel * delta
	kick_pos += kick_vel * delta

	# Sway: lag a little behind look changes of the head
	var look := Vector2.ZERO
	var head := camera.get_parent() as Node3D
	if head != null:
		var e := head.global_basis.get_euler()
		look = Vector2(e.y, e.x)
	if have_last_look:
		var d := look - last_look
		d.x = wrapf(d.x, -PI, PI)
		sway += Vector2(-d.x, d.y) * Tuning.VIEW_SWAY_SCALE
	last_look = look
	have_last_look = true
	sway = sway.limit_length(Tuning.VIEW_SWAY_MAX)
	sway = sway.lerp(Vector2.ZERO, clamp(Tuning.VIEW_SWAY_RETURN * delta, 0.0, 1.0))
	var sway_mult: float = lerp(1.0, Tuning.ADS_SWAY_MULT, ads)

	var base := VIEW_BASE.lerp(Tuning.ADS_VIEW_POS, ads)
	var sprint_pos: Vector3 = Tuning.GUN_SPRINT_POSE_POS * sprint_k
	var sprint_rot: Vector3 = Tuning.GUN_SPRINT_POSE_ROT_DEG * sprint_k
	viewmodel.position = base + kick_pos + Vector3(sway.x, sway.y, 0.0) * sway_mult + reload_pos + inspect_pos \
		+ sprint_pos + Vector3(0.0, _land_pos, 0.0)
	viewmodel.rotation = Vector3(
		kick_pos.z * Tuning.VIEW_KICK_PITCH + deg_to_rad(reload_rot.x + inspect_rot.x + sprint_rot.x) + _land_pos * 1.5,
		deg_to_rad(reload_rot.y + inspect_rot.y + sprint_rot.y),
		deg_to_rad(reload_rot.z + inspect_rot.z + sprint_rot.z))


## Hooks the player's landed(runner, impact_speed) signal once the player exists.
func _connect_landed() -> void:
	var p := _get_shooter()
	if p == null or p == _landed_source or not p.has_signal("landed"):
		return
	_landed_source = p
	if not p.is_connected("landed", _on_landed):
		p.connect("landed", _on_landed)


## Landing weight: the viewmodel dips briefly, more for harder landings. Public so other
## landing sources (anim events) can call it.
func _on_landed(_runner = null, impact_speed = 6.0) -> void:
	var s: float = float(impact_speed) if (impact_speed is float or impact_speed is int) else 6.0
	var dip: float = minf(absf(s) * Tuning.GUN_LAND_DIP_SCALE, Tuning.GUN_LAND_DIP_MAX)
	_land_vel -= dip * sqrt(Tuning.GUN_LAND_DIP_STIFFNESS)


func _on_pre_draw() -> void:
	if _fov_applied or camera == null or not is_instance_valid(camera):
		return
	var mult: float = lerp(1.0, ads_fov_mult, ads)
	if absf(mult - 1.0) < 0.0005 and _fov_punch < 0.001:
		return
	_fov_raw = camera.fov
	camera.fov = clampf(_fov_raw * mult + _fov_punch, 1.0, 179.0)
	_fov_applied = true


func _on_post_draw() -> void:
	if not _fov_applied:
		return
	_fov_applied = false
	if camera != null and is_instance_valid(camera):
		camera.fov = _fov_raw


func _start_reload() -> void:
	if reloading or ammo >= mag_size:
		return
	reloading = true
	var empty := ammo <= 0
	reload_duration = reload_empty if empty else reload_tactical
	_cancel_inspect()
	_play_reload_anim(reload_duration)
	reload_started.emit(_get_shooter())
	if empty:
		var bolt_at: float = reload_duration * clampf(Tuning.GUN_BOLT_RELEASE_AT, 0.0, 1.0)
		await get_tree().create_timer(bolt_at).timeout
		if not is_instance_valid(self) or not is_inside_tree():
			return
		kick_vel.z -= Tuning.GUN_BOLT_KICK
		kick_vel.y += Tuning.GUN_BOLT_KICK * 0.3
		bolt_released.emit(_get_shooter())
		await get_tree().create_timer(maxf(reload_duration - bolt_at, 0.01)).timeout
	else:
		await get_tree().create_timer(reload_duration).timeout
	if not is_instance_valid(self):
		return
	ammo = mag_size
	_low_ammo_sent = false
	reloading = false
	reload_finished.emit(_get_shooter())


func _start_inspect() -> void:
	if disabled or inspecting or reloading:
		return
	if Input.is_action_pressed("fire") or Input.is_action_pressed("aim"):
		return
	if cooldown > 0.0 or aim_amount > 0.05:
		return
	inspecting = true
	_inspect_left = _inspect_time
	if _inspect_tween != null and _inspect_tween.is_valid():
		_inspect_tween.kill()
	var hold: float = maxf(_inspect_time - INSPECT_IN_TIME - INSPECT_OUT_TIME, 0.01)
	var tw := create_tween()
	_inspect_tween = tw
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Lift and roll the weapon toward the player
	tw.tween_property(self, "inspect_pos", INSPECT_LIFT, INSPECT_IN_TIME)
	tw.parallel().tween_property(self, "inspect_rot", Vector3(8.0, 12.0, INSPECT_ROLL_DEG), INSPECT_IN_TIME)
	# Slow turn while holding it up
	tw.tween_property(self, "inspect_rot", Vector3(4.0, -6.0, INSPECT_ROLL_DEG * 0.85), hold)
	# Back to the ready pose
	tw.tween_property(self, "inspect_pos", Vector3.ZERO, INSPECT_OUT_TIME)
	tw.parallel().tween_property(self, "inspect_rot", Vector3.ZERO, INSPECT_OUT_TIME)
	inspect_started.emit(_get_shooter())


func _cancel_inspect() -> void:
	if not inspecting and inspect_pos == Vector3.ZERO and inspect_rot == Vector3.ZERO:
		return
	inspecting = false
	_inspect_left = 0.0
	if _inspect_tween != null and _inspect_tween.is_valid():
		_inspect_tween.kill()
	_inspect_tween = null
	if not is_inside_tree():
		inspect_pos = Vector3.ZERO
		inspect_rot = Vector3.ZERO
		return
	var tw := create_tween()
	_inspect_tween = tw
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "inspect_pos", Vector3.ZERO, INSPECT_CANCEL_TIME)
	tw.parallel().tween_property(self, "inspect_rot", Vector3.ZERO, INSPECT_CANCEL_TIME)


func _play_reload_anim(total: float = Tuning.GUN_RELOAD) -> void:
	if disabled or magazine == null:
		return
	if _reload_tween != null and _reload_tween.is_valid():
		_reload_tween.kill()
	var t_down: float = total * Tuning.RELOAD_PHASE_DOWN
	var t_out: float = total * Tuning.RELOAD_PHASE_MAG_OUT
	var t_in: float = total * Tuning.RELOAD_PHASE_MAG_IN
	var t_up: float = max(total - t_down - t_out - t_in, 0.01)
	var mag_low := MAG_BASE + Vector3(0.0, -Tuning.RELOAD_MAG_DROP, 0.0)

	var tw := create_tween()
	_reload_tween = tw
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Down and tilted
	tw.tween_property(self, "reload_pos", Tuning.RELOAD_DIP, t_down)
	tw.parallel().tween_property(self, "reload_rot", Tuning.RELOAD_TILT_DEG, t_down)
	# Magazine drops out
	tw.tween_property(magazine, "position", mag_low, t_out).set_ease(Tween.EASE_IN)
	# Fresh magazine comes back up
	tw.tween_property(magazine, "position", MAG_BASE, t_in).set_ease(Tween.EASE_OUT)
	# Viewmodel returns
	tw.tween_property(self, "reload_pos", Vector3.ZERO, t_up)
	tw.parallel().tween_property(self, "reload_rot", Vector3.ZERO, t_up)


func _fire() -> void:
	cooldown = maxf(cooldown, -0.05) + 60.0 / rpm
	ammo -= 1
	_cancel_inspect()
	if ammo <= Tuning.GUN_LOW_AMMO and not _low_ammo_sent:
		_low_ammo_sent = true
		ammo_low.emit(_get_shooter(), ammo)

	# Spread: perfect first shot after idle, else the hip cone plus bloom (tightens with ADS).
	var first_shot := since_shot >= Tuning.FIRST_SHOT_IDLE
	var bloom := current_bloom()
	var spread_deg := 0.0
	if not first_shot:
		spread_deg = lerpf(hip_spread_deg + bloom, ads_spread_deg, ads)
	_bloom_peak = minf(bloom + Tuning.HIP_BLOOM_PER_SHOT_DEG, Tuning.HIP_BLOOM_MAX_DEG)

	var dir := -camera.global_basis.z
	if spread_deg > 0.0:
		var r := deg_to_rad(spread_deg) * sqrt(randf())
		var a := randf() * TAU
		dir = (dir + camera.global_basis.x * (tan(r) * cos(a)) + camera.global_basis.y * (tan(r) * sin(a))).normalized()
	var from := camera.global_position
	var to := from + dir * Tuning.GUN_RANGE
	var query := PhysicsRayQueryParameters3D.create(from, to)
	if player != null and player is CollisionObject3D:
		query.exclude = [(player as CollisionObject3D).get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var end_point := to
	if not hit.is_empty():
		var collider = hit.get("collider")
		var point: Vector3 = hit.position
		var normal: Vector3 = hit.normal
		end_point = point
		if collider != null and is_instance_valid(collider) and collider.has_method("hit"):
			var headshot := _is_headshot(collider, hit)
			collider.hit(damage * (headshot_mult if headshot else 1.0), point)
			shot_hit.emit(_get_shooter(), collider, headshot)
		_place_decal(point, normal, collider)
		_spawn_sparks(point, normal)

	# Tracer from the muzzle
	var muzzle_pos := from
	if viewmodel.is_inside_tree():
		muzzle_pos = muzzle_light.global_position
	_spawn_tracer(muzzle_pos, end_point)

	# Muzzle flash
	muzzle_light.light_energy = Tuning.MUZZLE_FLASH_ENERGY
	muzzle_quad.visible = _procedural_visible
	muzzle_quad.rotation.z = randf() * TAU
	flash_time = Tuning.MUZZLE_FLASH_TIME

	# Recoil pattern
	if since_shot > Tuning.RECOIL_RESET_TIME:
		shot_index = 0
	since_shot = 0.0
	var pattern: Array = Tuning.RECOIL_PATTERN
	var idx := shot_index
	if idx >= pattern.size():
		var loop_from: int = clampi(Tuning.RECOIL_PATTERN_LOOP_FROM, 0, pattern.size() - 1)
		idx = loop_from + (idx - loop_from) % (pattern.size() - loop_from)
	var kick: Vector2 = pattern[idx]
	shot_index += 1
	var mult: float = lerp(1.0, Tuning.ADS_RECOIL_MULT, ads)
	var jitter := Tuning.RECOIL_JITTER_DEG
	recoil_pitch += deg_to_rad(kick.y + randf_range(-jitter, jitter)) * mult
	recoil_yaw -= deg_to_rad(kick.x + randf_range(-jitter, jitter)) * mult
	kick_vel.z += Tuning.VIEW_KICK_BACK * mult
	kick_vel.x += randf_range(-Tuning.VIEW_KICK_SIDE, Tuning.VIEW_KICK_SIDE) * mult
	kick_vel.y += Tuning.VIEW_KICK_UP * mult
	_fov_punch = Tuning.SHOT_FOV_PUNCH_DEG
	weapon_fired.emit(_get_shooter())


## Current hip bloom in degrees; falls to zero HIP_BLOOM_RECOVER seconds after the last shot.
func current_bloom() -> float:
	var t: float = clampf(since_shot / maxf(Tuning.HIP_BLOOM_RECOVER, 0.001), 0.0, 1.0)
	return _bloom_peak * (1.0 - t)


## Current total spread cone in degrees (0 when the next shot is a perfect first shot).
func current_spread_deg() -> float:
	if since_shot >= Tuning.FIRST_SHOT_IDLE:
		return 0.0
	return lerpf(hip_spread_deg + current_bloom(), ads_spread_deg, ads)


## Headshot when the hit collider (or its shape owner) is tagged as a head: meta "headshot" or
## "head", group "head" or "headshot", or a name containing "head".
func _is_headshot(collider: Object, hit: Dictionary) -> bool:
	var nodes: Array = [collider]
	if collider is CollisionObject3D and hit.has("shape"):
		var co := collider as CollisionObject3D
		var owner_id := co.shape_find_owner(int(hit["shape"]))
		if owner_id >= 0:
			var so = co.shape_owner_get_owner(owner_id)
			if so is Node and so != collider:
				nodes.append(so)
	for n in nodes:
		if n == null or not is_instance_valid(n):
			continue
		if n.has_meta("headshot") and bool(n.get_meta("headshot")):
			return true
		if n.has_meta("head") and bool(n.get_meta("head")):
			return true
		if n is Node:
			var node := n as Node
			if node.is_in_group("head") or node.is_in_group("headshot"):
				return true
			if node != collider and String(node.name).to_lower().contains("head"):
				return true
	if collider is Node and String((collider as Node).name).to_lower().contains("head"):
		return true
	return false


func _effect_parent() -> Node:
	var parent: Node = get_tree().current_scene
	if parent == null:
		parent = get_parent()
	return parent


func _basis_facing(dir: Vector3) -> Basis:
	# Basis whose +Z points along dir.
	var z := dir.normalized()
	var up := Vector3.UP
	if absf(z.dot(up)) > 0.98:
		up = Vector3.RIGHT
	var x := up.cross(z).normalized()
	var y := z.cross(x)
	return Basis(x, y, z)


func _spawn_tracer(from: Vector3, to: Vector3) -> void:
	var parent := _effect_parent()
	if parent == null:
		return
	var dir := to - from
	var length := dir.length()
	if length < 0.05:
		return
	var mesh := BoxMesh.new()
	mesh.size = Vector3(Tuning.TRACER_WIDTH, Tuning.TRACER_WIDTH, length)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Tuning.TRACER_COLOR
	mat.emission_enabled = true
	mat.emission = Tuning.TRACER_COLOR
	mat.emission_energy_multiplier = Tuning.TRACER_EMISSION
	var tracer := MeshInstance3D.new()
	tracer.mesh = mesh
	tracer.material_override = mat
	tracer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(tracer)
	tracer.global_transform = Transform3D(_basis_facing(dir), from + dir * 0.5)
	var faded := Tuning.TRACER_COLOR
	faded.a = 0.0
	var tw := tracer.create_tween()
	tw.tween_property(mat, "albedo_color", faded, Tuning.TRACER_FADE)
	tw.parallel().tween_property(mat, "emission_energy_multiplier", 0.0, Tuning.TRACER_FADE)
	tw.tween_callback(tracer.queue_free)


func _place_decal(point: Vector3, normal: Vector3, collider) -> void:
	var parent: Node = null
	if collider is Node3D and is_instance_valid(collider):
		parent = collider
	else:
		parent = _effect_parent()
	if parent == null or _decal_mesh == null:
		return
	if normal.length_squared() < 0.0001:
		normal = Vector3.UP

	var decal: MeshInstance3D = null
	if _decals.size() < Tuning.DECAL_POOL_SIZE:
		decal = MeshInstance3D.new()
		decal.mesh = _decal_mesh
		decal.material_override = _decal_mat
		decal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(decal)
		_decals.append(decal)
	else:
		# Reuse the oldest; replace it if its parent was freed.
		var i := _decal_next % _decals.size()
		_decal_next = (i + 1) % _decals.size()
		decal = _decals[i] if is_instance_valid(_decals[i]) else null
		if decal == null:
			decal = MeshInstance3D.new()
			decal.mesh = _decal_mesh
			decal.material_override = _decal_mat
			decal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_decals[i] = decal
			parent.add_child(decal)
		elif decal.get_parent() != parent:
			if decal.get_parent() != null:
				decal.get_parent().remove_child(decal)
			parent.add_child(decal)
	if not decal.is_inside_tree():
		return
	var b := _basis_facing(normal).rotated(normal.normalized(), randf() * TAU)
	decal.global_transform = Transform3D(b, point + normal.normalized() * Tuning.DECAL_OFFSET)


func _spawn_sparks(point: Vector3, normal: Vector3) -> void:
	var parent := _effect_parent()
	if parent == null or _spark_process == null:
		return
	if normal.length_squared() < 0.0001:
		normal = Vector3.UP
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.amount = Tuning.SPARK_AMOUNT
	p.lifetime = Tuning.SPARK_LIFETIME
	p.explosiveness = 1.0
	p.process_material = _spark_process
	p.draw_pass_1 = _spark_mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_transform = Transform3D(_basis_facing(normal), point + normal.normalized() * Tuning.DECAL_OFFSET)
	p.emitting = true
	get_tree().create_timer(Tuning.SPARK_LIFETIME + Tuning.SPARK_CLEANUP_MARGIN).timeout.connect(p.queue_free)
