extends Node3D
## Carbine: hitscan fire, magazine and reload, procedural camera recoil and viewmodel kick.

const Tuning = preload("res://scripts/tuning.gd")

const VIEW_BASE := Vector3(0.22, -0.2, -0.45)
const BARREL_TIP := Vector3(0.0, 0.02, -0.47)

var camera: Camera3D
var player: Node
var disabled := false

var viewmodel := Node3D.new()
var muzzle_light := OmniLight3D.new()
var flash_time := 0.0

var ammo := Tuning.GUN_MAG
var reloading := false
var cooldown := 0.0

var recoil_pitch := 0.0
var recoil_yaw := 0.0
var kick_pos := Vector3.ZERO
var kick_vel := Vector3.ZERO

var sway := Vector2.ZERO
var last_look := Vector2.ZERO
var have_last_look := false


func _ready() -> void:
	add_to_group("gun")
	camera = get_tree().get_first_node_in_group("player_camera") as Camera3D
	player = get_tree().get_first_node_in_group("player")
	if camera == null:
		disabled = true
		return
	_build_viewmodel()
	camera.add_child.call_deferred(viewmodel)


func _build_viewmodel() -> void:
	viewmodel.name = "Viewmodel"
	viewmodel.position = VIEW_BASE

	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.12, 0.12, 0.13)
	metal.roughness = 0.5
	metal.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST

	var strip := StandardMaterial3D.new()
	strip.albedo_color = Color(1, 0.15, 0.1)
	strip.emission_enabled = true
	strip.emission = Color(1, 0.15, 0.1)
	strip.emission_energy_multiplier = 3.0

	_add_piece(Vector3(0.07, 0.1, 0.42), Vector3(0.0, 0.0, 0.0), metal)       # receiver
	_add_piece(Vector3(0.03, 0.03, 0.25), Vector3(0.0, 0.02, -0.335), metal)  # barrel
	_add_piece(Vector3(0.05, 0.14, 0.07), Vector3(0.0, -0.11, -0.06), metal)  # magazine
	_add_piece(Vector3(0.06, 0.08, 0.16), Vector3(0.0, -0.02, 0.29), metal)   # stock
	_add_piece(Vector3(0.072, 0.012, 0.3), Vector3(0.0, 0.03, -0.02), strip)  # emissive strip

	muzzle_light.name = "MuzzleFlash"
	muzzle_light.position = BARREL_TIP
	muzzle_light.light_color = Color(1.0, 0.6, 0.2)
	muzzle_light.light_energy = 0.0
	muzzle_light.omni_range = 4.0
	muzzle_light.shadow_enabled = false
	viewmodel.add_child(muzzle_light)


func _add_piece(size: Vector3, pos: Vector3, mat: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	viewmodel.add_child(mi)


func _process(delta: float) -> void:
	if disabled or camera == null or not is_instance_valid(camera):
		return

	cooldown = max(cooldown - delta, 0.0)

	if Input.is_action_just_pressed("reload"):
		_start_reload()

	if Input.is_action_pressed("fire") and cooldown <= 0.0 and ammo > 0 and not reloading:
		_fire()

	# Muzzle flash
	if flash_time > 0.0:
		flash_time -= delta
		if flash_time <= 0.0:
			muzzle_light.light_energy = 0.0

	# Camera recoil (camera is a child of the head, so this adds to aim)
	camera.rotation.x = recoil_pitch
	camera.rotation.y = recoil_yaw
	recoil_pitch = lerp(recoil_pitch, 0.0, clamp(Tuning.RECOIL_RETURN * delta, 0.0, 1.0))
	recoil_yaw = lerp(recoil_yaw, 0.0, clamp(Tuning.RECOIL_RETURN * delta, 0.0, 1.0))

	# Viewmodel kick spring-damper
	var accel := -300.0 * kick_pos - 25.0 * kick_vel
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
		sway += Vector2(-d.x, d.y) * 0.6
	last_look = look
	have_last_look = true
	sway = sway.limit_length(0.04)
	sway = sway.lerp(Vector2.ZERO, clamp(8.0 * delta, 0.0, 1.0))

	viewmodel.position = VIEW_BASE + kick_pos + Vector3(sway.x, sway.y, 0.0)
	viewmodel.rotation.x = kick_pos.z * 2.0


func _start_reload() -> void:
	if reloading or ammo >= Tuning.GUN_MAG:
		return
	reloading = true
	await get_tree().create_timer(Tuning.GUN_RELOAD).timeout
	if not is_instance_valid(self):
		return
	ammo = Tuning.GUN_MAG
	reloading = false


func _fire() -> void:
	cooldown = 60.0 / Tuning.GUN_RPM
	ammo -= 1

	var from := camera.global_position
	var to := from - camera.global_basis.z * Tuning.GUN_RANGE
	var query := PhysicsRayQueryParameters3D.create(from, to)
	if player != null and player is CollisionObject3D:
		query.exclude = [(player as CollisionObject3D).get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var collider = hit.get("collider")
		var point: Vector3 = hit.position
		if collider != null and collider.has_method("hit"):
			collider.hit(Tuning.GUN_DAMAGE, point)
		_spawn_spark(point)

	# Muzzle flash
	muzzle_light.light_energy = 4.0
	flash_time = 0.04

	# Recoil
	recoil_pitch += deg_to_rad(Tuning.RECOIL_PITCH_DEG)
	recoil_yaw += deg_to_rad(randf_range(-Tuning.RECOIL_YAW_DEG, Tuning.RECOIL_YAW_DEG))
	kick_vel.z += 1.2
	kick_vel.x += randf_range(-0.2, 0.2)


func _spawn_spark(point: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.05, 0.05, 0.05)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.9, 0.2)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.85, 0.2)
	mat.emission_energy_multiplier = 4.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var spark := MeshInstance3D.new()
	spark.mesh = mesh
	spark.material_override = mat
	spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var parent: Node = get_tree().current_scene
	if parent == null:
		parent = get_parent()
	if parent == null:
		return
	parent.add_child(spark)
	spark.global_position = point
	get_tree().create_timer(0.08).timeout.connect(spark.queue_free)
