class_name GlassPane
extends StaticBody3D
## Breakable glass pane with a metal frame that never breaks. Builds everything in code in _ready.
## Shatters when shot (hit(damage, point), same signature as range_targets.gd, so gun.gd breaks it
## through its raycast) or when the player enters the crash zone at GLASS_CRASH_MIN_SPEED or more.
## Below that speed the pane stays solid. Respawns after GLASS_RESPAWN_TIME.
## The node origin sits at the bottom center of the pane; the pane faces local +Z / -Z.

signal shattered(by_player: bool)
signal restored

const Tuning = preload("res://scripts/tuning.gd")
const AUDIO_BUSES_PATH := "res://scripts/audio/audio_buses.gd"

const FRAME_W := 0.08
const CRASH_MARGIN := 0.6  # how far the crash zone reaches in front of and behind the pane
const RESPAWN_RETRY := 0.5
const SHAKE_AMOUNT := 0.25
const SFX_RATE := 22050.0
const SFX_LEN := 0.35

@export var size: Vector3 = Vector3(2.0, 2.5, 0.05)

var broken := false
var _pivot: Node3D = null
var _pane_mesh: MeshInstance3D = null
var _pane_col: CollisionShape3D = null
var _zone: Area3D = null
var _mat: StandardMaterial3D = null
var _player_in_zone: Node3D = null
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("damageable")
	add_to_group("glass_pane")
	_rng.randomize()
	collision_layer = 1
	_mat = _make_glass_material()
	_build_pane()
	_build_frame()
	_build_zone()


# Build ---------------------------------------------------------------------------------------------------

func _make_glass_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.82, 0.85, 0.86, 0.22)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.roughness = 0.1
	m.metallic = 0.2
	m.rim_enabled = true
	m.rim = 0.6
	m.rim_tint = 0.2
	m.emission_enabled = true
	m.emission = Color(0.90, 0.92, 0.93)
	m.emission_energy_multiplier = 0.0
	return m


func _build_pane() -> void:
	_pivot = Node3D.new()
	_pivot.name = "PanePivot"
	add_child(_pivot)
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = _mat
	_pane_mesh = MeshInstance3D.new()
	_pane_mesh.mesh = bm
	_pane_mesh.position = Vector3(0.0, size.y * 0.5, 0.0)
	_pane_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pivot.add_child(_pane_mesh)
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, size.y, maxf(size.z, 0.05))
	_pane_col = CollisionShape3D.new()
	_pane_col.shape = shape
	_pane_col.position = Vector3(0.0, size.y * 0.5, 0.0)
	add_child(_pane_col)


func _build_frame() -> void:
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.22, 0.23, 0.26)
	fm.metallic = 0.8
	fm.roughness = 0.5
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	fm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var d := maxf(size.z, 0.05) + 0.04
	var w := size.x + FRAME_W * 2.0
	# Top and bottom strips, then left and right.
	_frame_strip(Vector3(w, FRAME_W, d), Vector3(0.0, size.y + FRAME_W * 0.5, 0.0), fm)
	_frame_strip(Vector3(w, FRAME_W, d), Vector3(0.0, -FRAME_W * 0.5, 0.0), fm)
	_frame_strip(Vector3(FRAME_W, size.y, d), Vector3(-(size.x + FRAME_W) * 0.5, size.y * 0.5, 0.0), fm)
	_frame_strip(Vector3(FRAME_W, size.y, d), Vector3((size.x + FRAME_W) * 0.5, size.y * 0.5, 0.0), fm)


func _frame_strip(strip_size: Vector3, pos: Vector3, m: Material) -> void:
	var bm := BoxMesh.new()
	bm.size = strip_size
	bm.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.position = pos
	add_child(mi)
	var shape := BoxShape3D.new()
	shape.size = strip_size
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = pos
	add_child(col)


func _build_zone() -> void:
	_zone = Area3D.new()
	_zone.name = "CrashZone"
	_zone.collision_layer = 0
	_zone.collision_mask = 1  # the player's layer
	_zone.monitorable = false
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x + 0.2, size.y + 0.2, maxf(size.z, 0.05) + CRASH_MARGIN * 2.0)
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = Vector3(0.0, size.y * 0.5, 0.0)
	_zone.add_child(col)
	add_child(_zone)
	_zone.body_entered.connect(_on_body_entered)
	_zone.body_exited.connect(_on_body_exited)


# Crash ---------------------------------------------------------------------------------------------------

func _on_body_entered(body: Node3D) -> void:
	if body != null and body.is_in_group("player"):
		_player_in_zone = body
		_try_crash()


func _on_body_exited(body: Node3D) -> void:
	if body == _player_in_zone:
		_player_in_zone = null


func _physics_process(_delta: float) -> void:
	if _player_in_zone != null:
		if not is_instance_valid(_player_in_zone):
			_player_in_zone = null
			return
		_try_crash()


func _try_crash() -> void:
	if broken or _player_in_zone == null:
		return
	var body := _player_in_zone
	if not (body is CharacterBody3D):
		return
	var cb := body as CharacterBody3D
	var v := cb.velocity
	var hv := Vector3(v.x, 0.0, v.z)
	if hv.length() < Tuning.GLASS_CRASH_MIN_SPEED:
		return
	# Only when moving toward the pane, not running away from it inside the zone.
	var normal := global_transform.basis.z.normalized()
	var to_pane := global_position - cb.global_position
	var side := signf(normal.dot(to_pane))
	if side == 0.0:
		side = 1.0
	if hv.dot(normal * side) <= 0.0:
		return
	cb.velocity = v * Tuning.GLASS_CRASH_SPEED_KEEP
	_camera_kick()
	_shatter(hv.normalized(), true, cb.global_position + Vector3(0.0, 1.0, 0.0))


func _camera_kick() -> void:
	var shake := get_tree().get_first_node_in_group("screen_shake")
	if shake == null:
		return
	if shake.has_method("shake_hit"):
		shake.call("shake_hit", SHAKE_AMOUNT)
	elif shake.has_method("add_trauma"):
		shake.call("add_trauma", SHAKE_AMOUNT)


# Bullet hits ---------------------------------------------------------------------------------------------

## Same signature as the range targets so gun.gd's raycast breaks the pane. Any hit shatters it.
func hit(_damage: float, point: Vector3) -> void:
	if broken:
		return
	var dir := point - _shot_origin()
	if dir.length_squared() < 0.0001:
		dir = -global_transform.basis.z
	_shatter(dir.normalized(), false, point)


func _shot_origin() -> Vector3:
	var vp := get_viewport()
	var cam: Camera3D = vp.get_camera_3d() if vp != null else null
	if cam != null:
		return cam.global_position
	return global_position + global_transform.basis.z


# Shatter -------------------------------------------------------------------------------------------------

func _shatter(dir: Vector3, by_player: bool, origin: Vector3) -> void:
	if broken:
		return
	broken = true
	_pane_col.set_deferred("disabled", true)
	_pane_mesh.visible = false
	_spawn_shards(dir, origin)
	_play_crash_sound()
	shattered.emit(by_player)
	get_tree().create_timer(Tuning.GLASS_RESPAWN_TIME).timeout.connect(_try_respawn)


func _spawn_shards(dir: Vector3, origin: Vector3) -> void:
	var holder := get_parent()
	if holder == null:
		return
	var shard_mat := _mat.duplicate() as StandardMaterial3D
	shard_mat.emission_energy_multiplier = 0.0
	var count := int(Tuning.GLASS_SHARD_COUNT)
	var shards: Array[RigidBody3D] = []
	var flat_dir := dir
	if flat_dir.length_squared() < 0.0001:
		flat_dir = global_transform.basis.z
	for i in count:
		var shard := _make_shard(shard_mat)
		holder.add_child(shard)
		var local := Vector3(_rng.randf_range(-0.45, 0.45) * size.x, _rng.randf_range(0.05, 0.95) * size.y, 0.0)
		shard.global_position = global_transform * local
		shard.global_rotation = global_rotation
		var spread := Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(-0.1, 0.5), _rng.randf_range(-0.4, 0.4))
		# Shards near the impact fly harder.
		var near := clampf(1.5 - shard.global_position.distance_to(origin) * 0.5, 0.5, 1.5)
		shard.apply_central_impulse((flat_dir + spread).normalized() * Tuning.GLASS_SHARD_IMPULSE * near * shard.mass)
		shard.angular_velocity = Vector3(_rng.randf_range(-12.0, 12.0), _rng.randf_range(-12.0, 12.0), _rng.randf_range(-12.0, 12.0))
		shards.append(shard)
	var life: float = Tuning.GLASS_SHARD_LIFETIME
	var fade := minf(1.0, life * 0.5)
	var tween := holder.create_tween()
	tween.tween_interval(maxf(0.0, life - fade))
	tween.tween_property(shard_mat, "albedo_color:a", 0.0, fade)
	tween.tween_callback(_free_shards.bind(shards))


func _make_shard(m: Material) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.collision_layer = 0  # never blocks the player or bullets
	body.collision_mask = 1  # lands on the world
	body.mass = 0.05
	var s := _rng.randf_range(0.12, 0.3)
	var verts := PackedVector3Array()
	var n := 3 if _rng.randf() < 0.5 else 4
	var start := _rng.randf() * TAU
	for i in n:
		var ang := start + TAU * float(i) / float(n) + _rng.randf_range(-0.4, 0.4)
		var r := s * _rng.randf_range(0.6, 1.0)
		verts.append(Vector3(cos(ang) * r, sin(ang) * r, 0.0))
	var tris := PackedVector3Array()
	for i in range(1, n - 1):
		tris.append(verts[0])
		tris.append(verts[i])
		tris.append(verts[i + 1])
	var normals := PackedVector3Array()
	for i in tris.size():
		normals.append(Vector3(0.0, 0.0, 1.0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = tris
	arrays[Mesh.ARRAY_NORMAL] = normals
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	am.surface_set_material(0, m)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)
	var shape := BoxShape3D.new()
	shape.size = Vector3(s, s, 0.02)
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	return body


func _free_shards(shards: Array[RigidBody3D]) -> void:
	for s in shards:
		if is_instance_valid(s):
			s.queue_free()


# Sound ---------------------------------------------------------------------------------------------------

func _play_crash_sound() -> void:
	var bus := "Master"
	if ResourceLoader.exists(AUDIO_BUSES_PATH):
		var buses = load(AUDIO_BUSES_PATH)
		if buses != null:
			buses.ensure()
	if AudioServer.get_bus_index("SFX") != -1:
		bus = "SFX"
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = SFX_RATE
	gen.buffer_length = SFX_LEN + 0.15
	var player := AudioStreamPlayer3D.new()
	player.stream = gen
	player.bus = bus
	player.unit_size = 6.0
	player.volume_db = -4.0
	add_child(player)
	player.position = Vector3(0.0, size.y * 0.5, 0.0)
	player.play()
	var pb := player.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb != null:
		var frames := int(SFX_RATE * SFX_LEN)
		var avail := pb.get_frames_available()
		frames = mini(frames, avail)
		var prev_in := 0.0
		var prev_out := 0.0
		# A few bright pings on top of the noise for the glassy tinkle.
		var pings: Array[Vector2] = []
		for k in 5:
			pings.append(Vector2(_rng.randf_range(2500.0, 6000.0), _rng.randf_range(0.0, SFX_LEN * 0.5)))
		var buf := PackedVector2Array()
		buf.resize(frames)
		for i in frames:
			var t := float(i) / SFX_RATE
			var noise := _rng.randf_range(-1.0, 1.0)
			# One pole high-pass: keeps the hiss, drops the thump.
			var hp := 0.85 * (prev_out + noise - prev_in)
			prev_in = noise
			prev_out = hp
			var s := hp * exp(-t * 14.0)
			for p in pings:
				if t >= p.y:
					var pt := t - p.y
					s += 0.25 * sin(TAU * p.x * pt) * exp(-pt * 30.0)
			s = clampf(s * 0.7, -1.0, 1.0)
			buf[i] = Vector2(s, s)
		if frames > 0:
			pb.push_buffer(buf)
	get_tree().create_timer(SFX_LEN + 0.3).timeout.connect(player.queue_free)


# Respawn -------------------------------------------------------------------------------------------------

func _try_respawn() -> void:
	if not is_inside_tree() or not broken:
		return
	if _player_overlapping():
		get_tree().create_timer(RESPAWN_RETRY).timeout.connect(_try_respawn)
		return
	_restore()


func _player_overlapping() -> bool:
	if _zone == null:
		return false
	for b in _zone.get_overlapping_bodies():
		if b != null and b.is_in_group("player"):
			return true
	return false


func _restore() -> void:
	broken = false
	_pane_col.set_deferred("disabled", false)
	_pane_mesh.visible = true
	_pivot.scale = Vector3(1.0, 0.001, 1.0)
	_mat.emission_energy_multiplier = 2.5
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_pivot, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_mat, "emission_energy_multiplier", 0.0, 0.6)
	restored.emit()
