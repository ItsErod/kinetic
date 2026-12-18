class_name BoostRing
extends Node3D
## Flythrough boost ring built in code: a glowing cyan torus hung in midair with 8 slowly spinning
## teeth, a small centre light and a flat cylinder trigger facing local -Z. A body in group "player"
## or "bot" passing through gets a speed kick along the ring's facing (either side works: the pass
## direction follows the body's velocity). Like jump_pad.gd and updraft_fan.gd the push is applied
## from the prop side by writing the body's velocity; player.gd is not touched.
## Chain tracking lives in hub/hub_boost_rings.gd: it listens to ring_passed and calls apply_chain()
## back during the emit with the real chain count, which adds the chain bonus and sets the chime pitch.

signal ring_passed(body, chain_count)

const Tuning = preload("res://scripts/tuning.gd")
const QUIET_MODE_PATH := "res://scripts/debug/quiet_mode.gd"

const RING_COLOR := Color(0.1, 0.95, 1.0)
const FLASH_COLOR := Color(1.0, 1.0, 1.0)
const TUBE := 0.09
const TEETH := 8
const TOOTH_SIZE := Vector3(0.12, 0.28, 0.12)
const LIGHT_ENERGY := 0.6
const LIGHT_RANGE := 4.0
const FLASH_SCALE := 1.25
const FOV_KICK := 5.0
const SPEED_LINES_TIME := 0.35
const CHIME_RATE := 22050.0
const CHIME_SECONDS := 0.4
const CHIME_BASE_HZ := 880.0

@export var ring_radius: float = Tuning.RING_RADIUS
@export var boost: float = Tuning.RING_BOOST
@export var chain_id: int = 0
@export var order: int = 0

var _visual: Node3D
var _teeth_pivot: Node3D
var _mat: StandardMaterial3D
var _light: OmniLight3D
var _area: Area3D
var _audio: AudioStreamPlayer3D
var _flash_tween: Tween
var _cooldowns: Dictionary = {}  # instance id -> msec time when the body may trigger again
var _low_fx := false
var _pending_body: Node3D = null
var _pending_dir := Vector3.ZERO
var _chain_applied := false


func _ready() -> void:
	add_to_group("boost_rings")
	_build_visual()
	_build_light()
	_build_trigger()
	_build_audio()
	_low_fx = _detect_low_fx()
	if _low_fx and _light != null:
		_light.visible = false


func _process(delta: float) -> void:
	if _low_fx or _teeth_pivot == null:
		return
	_teeth_pivot.rotate_z(deg_to_rad(Tuning.RING_SPIN_DEG_S) * delta)


## Forward axis of the ring in world space (local -Z).
func forward() -> Vector3:
	return -global_basis.z.normalized()


# Build ------------------------------------------------------------------------------------------------------

func _build_visual() -> void:
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.vertex_color_use_as_albedo = false
	_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_mat.albedo_color = RING_COLOR
	_mat.emission_enabled = true
	_mat.emission = RING_COLOR
	_mat.emission_energy_multiplier = 2.0
	var torus := TorusMesh.new()
	torus.inner_radius = maxf(ring_radius - TUBE, 0.05)
	torus.outer_radius = ring_radius + TUBE
	torus.rings = 24
	torus.ring_segments = 6
	torus.material = _mat
	var mi := MeshInstance3D.new()
	mi.name = "Torus"
	mi.mesh = torus
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# TorusMesh lies in the XZ plane; tip it up so the hoop faces local -Z.
	mi.rotation.x = PI * 0.5
	_visual.add_child(mi)
	_teeth_pivot = Node3D.new()
	_teeth_pivot.name = "Teeth"
	_visual.add_child(_teeth_pivot)
	var box := BoxMesh.new()
	box.size = TOOTH_SIZE
	box.material = _mat
	var r := ring_radius + TUBE + TOOTH_SIZE.y * 0.5
	for i in TEETH:
		var a := TAU * float(i) / float(TEETH)
		var t := MeshInstance3D.new()
		t.name = "Tooth%d" % i
		t.mesh = box
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.position = Vector3(cos(a) * r, sin(a) * r, 0.0)
		t.rotation.z = a - PI * 0.5
		_teeth_pivot.add_child(t)


func _build_light() -> void:
	_light = OmniLight3D.new()
	_light.name = "RingLight"
	_light.light_color = RING_COLOR
	_light.light_energy = LIGHT_ENERGY
	_light.omni_range = LIGHT_RANGE
	_light.shadow_enabled = false
	add_child(_light)


func _build_trigger() -> void:
	_area = Area3D.new()
	_area.name = "Trigger"
	_area.collision_layer = 0
	_area.collision_mask = 0xFFFFFFFF
	_area.monitorable = false
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = ring_radius
	shape.height = Tuning.RING_TRIGGER_DEPTH
	col.shape = shape
	# Cylinder axis is local Y; turn it onto Z so the flat disc fills the hoop.
	col.rotation.x = PI * 0.5
	_area.add_child(col)
	add_child(_area)
	_area.body_entered.connect(_on_body_entered)


func _build_audio() -> void:
	_audio = AudioStreamPlayer3D.new()
	_audio.name = "Chime"
	_audio.unit_size = 10.0
	_audio.max_db = 0.0
	if AudioServer.get_bus_index("SFX") >= 0:
		_audio.bus = &"SFX"
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = CHIME_RATE
	gen.buffer_length = CHIME_SECONDS + 0.1
	_audio.stream = gen
	add_child(_audio)


func _detect_low_fx() -> bool:
	if ResourceLoader.exists(QUIET_MODE_PATH):
		var qm = load(QUIET_MODE_PATH)
		if qm != null and qm.has_method("is_quiet") and bool(qm.is_quiet()):
			return true
	if not is_inside_tree():
		return false
	if not get_tree().get_nodes_in_group("quiet_mode").is_empty():
		return true
	var qp := get_tree().get_first_node_in_group("quality_presets")
	if qp != null and qp.has_method("get_preset"):
		return str(qp.call("get_preset")).to_lower() == "low"
	return false


# Pass -------------------------------------------------------------------------------------------------------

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
	_cooldowns[id] = now + int(Tuning.RING_REARM * 1000.0)
	_prune_cooldowns(now)
	pass_through(body, is_player)


## Boosts body through this ring. Callable directly (e.g. by a bot planner or a test).
func pass_through(body: Node3D, is_player: bool = false) -> void:
	var v: Vector3 = body.get("velocity")
	var fwd := forward()
	var s := signf(v.dot(fwd))
	if s == 0.0:
		s = 1.0
	var dir := fwd * s
	var along := v.dot(dir)
	var lateral := v - dir * along
	if along < Tuning.RING_BOOST_MIN_EXIT:
		along = Tuning.RING_BOOST_MIN_EXIT
	along += boost
	var out := dir * along + lateral * Tuning.RING_LATERAL_KEEP
	out.y += Tuning.RING_UP_NUDGE
	body.set("velocity", out)
	_flash()
	if is_player:
		_player_feedback()
	# The chain tracker answers through apply_chain() while this signal is being emitted.
	_pending_body = body
	_pending_dir = dir
	_chain_applied = false
	ring_passed.emit(body, 1)
	if not _chain_applied:
		_chime(1, is_player)
	_pending_body = null


## Called by the chain tracker during ring_passed: adds bonus m/s along the pass direction and
## plays the chime pitched by chain_count.
func apply_chain(body: Node3D, chain_count: int, bonus: float = 0.0) -> void:
	if body == null or not is_instance_valid(body):
		return
	var dir := _pending_dir if body == _pending_body else forward()
	if bonus > 0.0 and "velocity" in body:
		body.set("velocity", (body.get("velocity") as Vector3) + dir * bonus)
	if body == _pending_body:
		_chain_applied = true
	_chime(chain_count, body.is_in_group("player"))


func _prune_cooldowns(now: int) -> void:
	if _cooldowns.size() < 32:
		return
	for k in _cooldowns.keys():
		if now >= int(_cooldowns[k]):
			_cooldowns.erase(k)


# Feedback ---------------------------------------------------------------------------------------------------

func _flash() -> void:
	if _mat == null or _visual == null:
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_mat.albedo_color = FLASH_COLOR
	_mat.emission = FLASH_COLOR
	_visual.scale = Vector3.ONE
	var half := Tuning.RING_FLASH_TIME * 0.5
	_flash_tween = create_tween()
	_flash_tween.set_parallel(true)
	_flash_tween.tween_property(_mat, "albedo_color", RING_COLOR, Tuning.RING_FLASH_TIME)
	_flash_tween.tween_property(_mat, "emission", RING_COLOR, Tuning.RING_FLASH_TIME)
	_flash_tween.tween_property(_visual, "scale", Vector3.ONE * FLASH_SCALE, half)
	_flash_tween.tween_property(_visual, "scale", Vector3.ONE, half).set_delay(half)


func _player_feedback() -> void:
	if not is_inside_tree():
		return
	var tree := get_tree()
	var shake := tree.get_first_node_in_group("screen_shake")
	if shake != null and is_instance_valid(shake) and shake.has_method("add_trauma"):
		shake.call("add_trauma", Tuning.RING_SHAKE)
	for n in tree.get_nodes_in_group("speed_lines"):
		_speed_lines_burst(n)
	var kick := tree.get_first_node_in_group("camera_fov_kick")
	if kick != null and is_instance_valid(kick) and kick.has_method("set_state_kick"):
		kick.call("set_state_kick", "boost_ring", FOV_KICK)


func _speed_lines_burst(n: Node) -> void:
	if n == null or not is_instance_valid(n):
		return
	# Leave lines alone that something else (a zipline ride) is already forcing on.
	if "forced" in n and bool(n.get("forced")):
		return
	if n.has_method("set_forced"):
		n.call("set_forced", true)
	elif "forced" in n:
		n.set("forced", true)
	else:
		return
	var t := get_tree().create_timer(SPEED_LINES_TIME)
	t.timeout.connect(func() -> void:
		if not is_instance_valid(n):
			return
		if n.has_method("set_forced"):
			n.call("set_forced", false)
		elif "forced" in n:
			n.set("forced", false))


func _chime(chain_count: int, is_player: bool) -> void:
	if not is_player or _audio == null or not is_inside_tree():
		return
	var pitch := 1.0 + Tuning.RING_CHAIN_PITCH_STEP * float(chain_count)
	_audio.stop()
	_audio.play()
	var pb = _audio.get_stream_playback()
	if not (pb is AudioStreamGeneratorPlayback):
		return
	var gp := pb as AudioStreamGeneratorPlayback
	var f := CHIME_BASE_HZ * pitch
	var n := mini(int(CHIME_SECONDS * CHIME_RATE), gp.get_frames_available())
	if n <= 0:
		return
	var buf := PackedVector2Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / CHIME_RATE
		var env := exp(-t * 9.0) * minf(t * 400.0, 1.0)
		var s := sin(TAU * f * t) * 0.6 + sin(TAU * f * 1.5 * t) * 0.25 + sin(TAU * f * 2.0 * t) * 0.15
		var a := s * env * 0.5
		buf[i] = Vector2(a, a)
	gp.push_buffer(buf)
