class_name JumpPad
extends Node3D
## Self-contained launch pad built in code: base slab, emissive hexagonal ring, pulsing light,
## drifting particles and an Area3D trigger. Bodies in group "player" or "bot" that have a
## velocity property are thrown along launch_velocity (local space, so the pad's yaw aims it),
## keeping part of their horizontal speed. Each body has its own cooldown so standing on the pad
## or landing back on it straight away doesn't retrigger it.

signal launched(body)

const Tuning = preload("res://scripts/tuning.gd")
const MESH_KIT_PATH := "res://scripts/game/mesh_kit.gd"

const BASE_SIZE := Vector3(1.6, 0.25, 1.6)
const TRIGGER_SIZE := Vector3(1.4, 1.0, 1.4)
const RING_COLOR := Color(0.1, 0.9, 1.0)
const RING_RADIUS := 0.55
const RING_SEGMENTS := 6
const RING_GLOW := 2.0
const RING_FLASH := 4.0
const RING_FLASH_TIME := 0.25
const LIGHT_RANGE := 3.5
const LIGHT_ENERGY := 1.2
const PARTICLES := 24
const SFX_PITCH_FALLBACK := 1.4

@export var launch_velocity: Vector3 = Vector3(0.0, Tuning.JUMP_PAD_UP_SPEED, -Tuning.JUMP_PAD_FWD_SPEED)
@export var preserve_horizontal: float = Tuning.JUMP_PAD_KEEP_H

var _ring_mat: StandardMaterial3D
var _light: OmniLight3D
var _area: Area3D
var _audio: AudioStreamPlayer3D
var _flash_tween: Tween
var _cooldowns: Dictionary = {}  # instance id -> msec time when the body may launch again
var _time := 0.0


func _ready() -> void:
	add_to_group("jump_pad")
	_build_base()
	_build_ring()
	_build_light()
	_build_trigger()
	_build_particles()
	_audio = AudioStreamPlayer3D.new()
	_audio.name = "PadSound"
	_audio.unit_size = 8.0
	_audio.max_db = 3.0
	if AudioServer.get_bus_index("SFX") >= 0:
		_audio.bus = &"SFX"
	add_child(_audio)


func _process(delta: float) -> void:
	_time += delta
	if _light != null:
		var s := sin(_time * TAU * Tuning.JUMP_PAD_PULSE_HZ)
		_light.light_energy = LIGHT_ENERGY * (0.75 + 0.25 * s)


# Build ------------------------------------------------------------------------------------------------------

func _base_material() -> StandardMaterial3D:
	if ResourceLoader.exists(MESH_KIT_PATH):
		var kit = load(MESH_KIT_PATH)
		if kit != null and kit.has_method("pbr"):
			var m = kit.pbr("gunmetal")
			if m is StandardMaterial3D:
				return m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.205, 0.21)
	mat.metallic = 0.55
	mat.roughness = 0.45
	return mat


func _build_base() -> void:
	var body := StaticBody3D.new()
	body.name = "Base"
	body.position.y = BASE_SIZE.y * 0.5
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = BASE_SIZE
	mesh.material = _base_material()
	mi.mesh = mesh
	body.add_child(mi)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = BASE_SIZE
	col.shape = shape
	body.add_child(col)
	add_child(body)


func _build_ring() -> void:
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.albedo_color = RING_COLOR
	_ring_mat.emission_enabled = true
	_ring_mat.emission = RING_COLOR
	_ring_mat.emission_energy_multiplier = RING_GLOW
	# Hexagon: each side spans 2 * r * tan(30 deg).
	var side := 2.0 * RING_RADIUS * tan(PI / RING_SEGMENTS) * 0.92
	var mesh := BoxMesh.new()
	mesh.size = Vector3(side, 0.03, 0.07)
	mesh.material = _ring_mat
	for i in RING_SEGMENTS:
		var a := TAU * float(i) / RING_SEGMENTS
		var seg := MeshInstance3D.new()
		seg.name = "Ring%d" % i
		seg.mesh = mesh
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		seg.position = Vector3(sin(a) * RING_RADIUS, BASE_SIZE.y + 0.015, cos(a) * RING_RADIUS)
		seg.rotation.y = a
		add_child(seg)


func _build_light() -> void:
	_light = OmniLight3D.new()
	_light.name = "PadLight"
	_light.light_color = RING_COLOR
	_light.omni_range = LIGHT_RANGE
	_light.light_energy = LIGHT_ENERGY
	_light.position.y = BASE_SIZE.y + 0.4
	add_child(_light)


func _build_trigger() -> void:
	_area = Area3D.new()
	_area.name = "Trigger"
	_area.collision_layer = 0
	_area.collision_mask = 0xFFFFFFFF
	_area.monitorable = false
	_area.position.y = BASE_SIZE.y + TRIGGER_SIZE.y * 0.5
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = TRIGGER_SIZE
	col.shape = shape
	_area.add_child(col)
	add_child(_area)
	_area.body_entered.connect(_on_body_entered)


func _particle_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(RING_COLOR.r, RING_COLOR.g, RING_COLOR.b, 0.7)
	return m


func _build_particles() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	quad.material = _particle_material()
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	var y := BASE_SIZE.y + 0.05
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		var cp := CPUParticles3D.new()
		cp.name = "Motes"
		cp.amount = PARTICLES
		cp.lifetime = 1.4
		cp.mesh = quad
		cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		cp.emission_box_extents = Vector3(RING_RADIUS, 0.0, RING_RADIUS)
		cp.direction = Vector3.UP
		cp.spread = 12.0
		cp.initial_velocity_min = 0.8
		cp.initial_velocity_max = 1.6
		cp.gravity = Vector3(0.0, 0.4, 0.0)
		cp.color_ramp = fade
		cp.position.y = y
		add_child(cp)
		return
	var gp := GPUParticles3D.new()
	gp.name = "Motes"
	gp.amount = PARTICLES
	gp.lifetime = 1.4
	gp.draw_pass_1 = quad
	gp.visibility_aabb = AABB(Vector3(-1.5, -0.5, -1.5), Vector3(3.0, 4.5, 3.0))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(RING_RADIUS, 0.0, RING_RADIUS)
	pm.direction = Vector3.UP
	pm.spread = 12.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.6
	pm.gravity = Vector3(0.0, 0.4, 0.0)
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	pm.color_ramp = ramp
	gp.process_material = pm
	gp.position.y = y
	add_child(gp)


# Launch -----------------------------------------------------------------------------------------------------

func _on_body_entered(body: Node3D) -> void:
	if body == null or not is_instance_valid(body):
		return
	var is_player := body.is_in_group("player")
	if not is_player and not body.is_in_group("bot"):
		return
	if not ("velocity" in body):
		return
	var id := body.get_instance_id()
	var now := Time.get_ticks_msec()
	if _cooldowns.has(id) and now < int(_cooldowns[id]):
		return
	_cooldowns[id] = now + int(Tuning.JUMP_PAD_COOLDOWN * 1000.0)
	_prune_cooldowns(now)
	launch(body, is_player)


## Throws body along this pad's arc. Callable directly (e.g. by a bot planner).
func launch(body: Node3D, is_player: bool = false) -> void:
	var v: Vector3 = body.get("velocity")
	var horizontal := Vector3(v.x, 0.0, v.z)
	if body.has_method("cancel_slide"):
		body.call("cancel_slide")
	if body.has_method("end_wallrun"):
		body.call("end_wallrun")
	body.set("velocity", global_basis * launch_velocity + horizontal * preserve_horizontal)
	for flag in ["has_double_jump", "can_double_jump", "air_jump_available", "has_air_jump"]:
		if flag in body and typeof(body.get(flag)) == TYPE_BOOL:
			body.set(flag, true)
	if "air_jumps_used" in body and typeof(body.get("air_jumps_used")) == TYPE_INT:
		body.set("air_jumps_used", 0)
	_flash_ring()
	_play_sound()
	if is_player:
		_player_feedback(body)
	launched.emit(body)


func _prune_cooldowns(now: int) -> void:
	if _cooldowns.size() < 32:
		return
	for k in _cooldowns.keys():
		if now >= int(_cooldowns[k]):
			_cooldowns.erase(k)


# Feedback ---------------------------------------------------------------------------------------------------

func _flash_ring() -> void:
	if _ring_mat == null:
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_ring_mat.emission_energy_multiplier = RING_FLASH
	_flash_tween = create_tween()
	_flash_tween.tween_property(_ring_mat, "emission_energy_multiplier", RING_GLOW, RING_FLASH_TIME)


func _find_sfx() -> Node:
	var n := get_node_or_null("/root/Sfx")
	if n != null:
		return n
	var p := get_parent()
	while p != null:
		var c := p.get_node_or_null("Sfx")
		if c != null:
			return c
		p = p.get_parent()
	return null


func _play_sound() -> void:
	if _audio == null:
		return
	var sfx := _find_sfx()
	if sfx == null:
		return
	if sfx.has_method("play_recipe"):
		sfx.call("play_recipe", "jump_pad", global_position)
		return
	var stream: AudioStream = null
	var pitch := SFX_PITCH_FALLBACK
	for prop in ["_snd_jump_pad", "_snd_jump", "_snd_land"]:
		if prop in sfx and sfx.get(prop) is AudioStream:
			stream = sfx.get(prop)
			if prop == "_snd_jump_pad":
				pitch = 1.0
			break
	if stream == null:
		return
	_audio.stream = stream
	_audio.pitch_scale = pitch
	_audio.play()


func _player_feedback(body: Node3D) -> void:
	var kicked := false
	var cam = body.get("camera") if "camera" in body else null
	if cam is Node and is_instance_valid(cam):
		for c in (cam as Node).get_children():
			if c is CameraFovKick or c.has_method("set_state_kick"):
				c.call("set_state_kick", "jump_pad", Tuning.JUMP_PAD_FOV_KICK)
				kicked = true
				break
	if not kicked and "fov_offset" in body:
		# player.gd adds fov_offset to its target fov: bump it and ease our share back out.
		var state := {"applied": Tuning.JUMP_PAD_FOV_KICK}
		body.set("fov_offset", float(body.get("fov_offset")) + Tuning.JUMP_PAD_FOV_KICK)
		var ease_out := func(k: float) -> void:
			if not is_instance_valid(body):
				return
			body.set("fov_offset", float(body.get("fov_offset")) - (float(state["applied"]) - k))
			state["applied"] = k
		var tw := body.create_tween()
		tw.tween_interval(0.15)
		tw.tween_method(ease_out, Tuning.JUMP_PAD_FOV_KICK, 0.0, 0.45)
	var shake := get_tree().get_first_node_in_group("screen_shake")
	if shake == null:
		shake = get_node_or_null("/root/ScreenShake")
	if shake != null and is_instance_valid(shake) and shake.has_method("add_trauma"):
		shake.call("add_trauma", Tuning.JUMP_PAD_SHAKE)
