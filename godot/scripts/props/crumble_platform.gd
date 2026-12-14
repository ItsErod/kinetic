class_name CrumblePlatform
extends Node3D
## Timed crumbling platform. Built entirely in code in _ready.
## State machine: IDLE -> PRIMED (first contact: tiles jitter, hazard edge blinks faster) -> FALLING
## (collision off, tiles drop with a tilt and fade, debris cubes) -> GONE (waits Tuning.CRUMBLE_RESPAWN)
## -> REBUILDING (tiles scale up with an emissive flash; collision returns once the sensor is clear) -> IDLE.
## The node origin sits at the centre of the top face; size is the full box size.
## All animation runs from _advance(delta) so tests can step the machine by hand without real time.

signal crumbled
signal rebuilt

enum State { IDLE, PRIMED, FALLING, GONE, REBUILDING }

const Tuning = preload("res://scripts/tuning.gd")
const MeshKit = preload("res://scripts/game/mesh_kit.gd")
const SFX_RECIPES_PATH := "res://scripts/audio/sfx_recipes.gd"

const CONCRETE := Color(0.32, 0.32, 0.34)
const HAZARD_YELLOW := Color(1.0, 0.78, 0.05)
const TILE_GAP := 0.04
const EDGE_W := 0.06  # hazard strip width
const EDGE_H := 0.03  # hazard strip height above the top face
const EDGE_GLOW := 2.2
const SENSOR_H := 0.35
const BLINK_HZ_START := 2.5
const BLINK_HZ_END := 16.0
const FALL_TILT_DEG := 35.0
const FLASH_GLOW := 4.0
const DEBRIS_SIZE := 0.12
const DEBRIS_LIFETIME := 1.5
const SOLID_LAYER := 1

@export var size: Vector3 = Vector3(2.0, 0.4, 2.0)
@export var phase_seed: int = 1

var state: int = State.IDLE

var _t := 0.0
var _blink_phase := 0.0
var _rng := RandomNumberGenerator.new()
var _body: StaticBody3D = null
var _col: CollisionShape3D = null
var _sensor: Area3D = null
var _tiles: Array[MeshInstance3D] = []
var _tile_base: Array[Vector3] = []
var _tile_tilt: Array[Vector3] = []
var _tile_mats: Array[StandardMaterial3D] = []
var _edge_mat: StandardMaterial3D = null
var _debris_mat: StandardMaterial3D = null
var _solid := true
var _audio: AudioStreamPlayer3D = null
var _streams: Dictionary = {}


func _ready() -> void:
	add_to_group("crumble_platforms")
	_rng.seed = phase_seed
	_build_body()
	_build_tiles()
	_build_sensor()
	_build_audio()


# Build ---------------------------------------------------------------------------------------------------

func _build_body() -> void:
	_body = StaticBody3D.new()
	_body.name = "Body"
	_body.collision_layer = SOLID_LAYER
	_body.collision_mask = 0
	add_child(_body)
	var shape := BoxShape3D.new()
	shape.size = size
	_col = CollisionShape3D.new()
	_col.shape = shape
	_col.position = Vector3(0.0, -size.y * 0.5, 0.0)
	_body.add_child(_col)


func _concrete_material() -> StandardMaterial3D:
	# mesh_kit "painted" preset tinted to the hub concrete, then PSX-ified (vertex shading, nearest filter).
	var m := MeshKit.pbr("painted", CONCRETE)
	m.clearcoat_enabled = false
	m.roughness = 0.85
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.emission_enabled = true
	m.emission = HAZARD_YELLOW
	m.emission_energy_multiplier = 0.0
	return m


func _build_tiles() -> void:
	_edge_mat = MeshKit.pbr("emissive", HAZARD_YELLOW)
	_edge_mat.emission = HAZARD_YELLOW
	_edge_mat.emission_energy_multiplier = EDGE_GLOW
	_edge_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_edge_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_debris_mat = _concrete_material()
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var tile_size := Vector3(hx - TILE_GAP, size.y, hz - TILE_GAP)
	for ix in 2:
		for iz in 2:
			var sx := -1.0 if ix == 0 else 1.0
			var sz := -1.0 if iz == 0 else 1.0
			var mat := _concrete_material()
			var bm := BoxMesh.new()
			bm.size = tile_size
			var tile := MeshInstance3D.new()
			tile.name = "Tile%d%d" % [ix, iz]
			tile.mesh = bm
			tile.material_override = mat
			var base := Vector3(sx * hx * 0.5, -size.y * 0.5, sz * hz * 0.5)
			tile.position = base
			add_child(tile)
			# Hazard strips along this tile's two outer edges (together they frame the platform).
			var top := size.y * 0.5 + EDGE_H * 0.5
			_edge_strip(tile, Vector3(tile_size.x, EDGE_H, EDGE_W),
				Vector3(0.0, top, sz * (tile_size.z - EDGE_W) * 0.5))
			_edge_strip(tile, Vector3(EDGE_W, EDGE_H, tile_size.z),
				Vector3(sx * (tile_size.x - EDGE_W) * 0.5, top, 0.0))
			_tiles.append(tile)
			_tile_base.append(base)
			_tile_mats.append(mat)
			_tile_tilt.append(Vector3.ZERO)


func _edge_strip(parent: Node3D, strip_size: Vector3, pos: Vector3) -> void:
	var bm := BoxMesh.new()
	bm.size = strip_size
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = _edge_mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _build_sensor() -> void:
	_sensor = Area3D.new()
	_sensor.name = "Sensor"
	_sensor.collision_layer = 0
	_sensor.collision_mask = 1 | 2  # player / bot bodies
	_sensor.monitorable = false
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x - 0.1, SENSOR_H, size.z - 0.1)
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = Vector3(0.0, SENSOR_H * 0.5 + 0.02, 0.0)
	_sensor.add_child(col)
	add_child(_sensor)
	_sensor.body_entered.connect(_on_sensor_body_entered)


func _build_audio() -> void:
	if not ResourceLoader.exists(SFX_RECIPES_PATH):
		return
	var R = load(SFX_RECIPES_PATH)
	if R == null:
		return
	if R.has_method("noise_burst") and R.has_method("click") and R.has_method("mix"):
		var crack = R.mix([R.click(0.03, 2600.0), R.noise_burst(0.12, 5000.0, 4.0, phase_seed)], [0.0, 0.0])
		if crack != null:
			_streams["crack"] = crack
	if R.has_method("noise_burst") and R.has_method("thump") and R.has_method("mix"):
		var rubble = R.mix([R.thump(140.0, 45.0, 0.3, 2.0), R.noise_burst(0.7, 900.0, 1.6, phase_seed + 3)], [0.0, 0.03])
		if rubble != null:
			_streams["rubble"] = rubble
	if R.has_method("thump"):
		var hum = R.thump(180.0, 360.0, maxf(Tuning.CRUMBLE_REBUILD_TIME, 0.2), 0.6)
		if hum != null:
			_streams["hum"] = hum
	if _streams.is_empty():
		return
	_audio = AudioStreamPlayer3D.new()
	_audio.name = "Audio"
	_audio.unit_size = 6.0
	_audio.max_distance = 40.0
	if AudioServer.get_bus_index("SFX") >= 0:
		_audio.bus = "SFX"
	add_child(_audio)


func _play(kind: String, vol_db: float = 0.0) -> void:
	if _audio == null or not is_instance_valid(_audio) or not _audio.is_inside_tree():
		return
	var s = _streams.get(kind)
	if s == null:
		return
	_audio.stream = s
	_audio.volume_db = vol_db
	_audio.pitch_scale = _rng.randf_range(0.92, 1.08)
	_audio.play()


# Public --------------------------------------------------------------------------------------------------

## Starts the crumble (same as a body landing on it). Ignored unless IDLE.
func trigger() -> void:
	if state == State.IDLE:
		_enter(State.PRIMED)


## Snaps straight back to a whole, solid, idle platform.
func reset() -> void:
	_rng.seed = phase_seed
	for i in _tiles.size():
		var tile := _tiles[i]
		tile.visible = true
		tile.position = _tile_base[i]
		tile.rotation = Vector3.ZERO
		tile.scale = Vector3.ONE
		_set_tile_alpha(i, 1.0)
		_tile_mats[i].emission_energy_multiplier = 0.0
	_edge_mat.emission_energy_multiplier = EDGE_GLOW
	_set_solid(true)
	_t = 0.0
	state = State.IDLE


func is_solid() -> bool:
	return _solid


func state_name() -> String:
	return State.keys()[state]


## Bodies (characters) currently standing in the sensor.
func sensor_bodies() -> Array:
	var out: Array = []
	if _sensor == null or not _sensor.is_inside_tree() or not _sensor.monitoring:
		return out
	for b in _sensor.get_overlapping_bodies():
		if _is_character(b):
			out.append(b)
	return out


# State machine -------------------------------------------------------------------------------------------

func _on_sensor_body_entered(body: Node) -> void:
	if _is_character(body):
		trigger()


func _is_character(body: Node) -> bool:
	return body != null and is_instance_valid(body) and (body is CharacterBody3D or body.is_in_group("player"))


func _physics_process(delta: float) -> void:
	_advance(delta)


func _advance(delta: float) -> void:
	_t += delta
	match state:
		State.IDLE:
			pass
		State.PRIMED:
			_update_primed(delta)
		State.FALLING:
			_update_falling()
		State.GONE:
			if _t >= Tuning.CRUMBLE_RESPAWN:
				_enter(State.REBUILDING)
		State.REBUILDING:
			_update_rebuilding()


func _enter(next: int) -> void:
	state = next
	_t = 0.0
	match next:
		State.PRIMED:
			_blink_phase = 0.0
			_play("crack", -4.0)
		State.FALLING:
			_set_solid(false)
			for i in _tiles.size():
				_tiles[i].position = _tile_base[i]
				_tile_tilt[i] = Vector3(
					deg_to_rad(_rng.randf_range(-FALL_TILT_DEG, FALL_TILT_DEG)),
					deg_to_rad(_rng.randf_range(-FALL_TILT_DEG, FALL_TILT_DEG) * 0.5),
					deg_to_rad(_rng.randf_range(-FALL_TILT_DEG, FALL_TILT_DEG)))
			_edge_mat.emission_energy_multiplier = 0.0
			_spawn_debris()
			_play("rubble")
			crumbled.emit()
		State.GONE:
			for tile in _tiles:
				tile.visible = false
		State.REBUILDING:
			for i in _tiles.size():
				var tile := _tiles[i]
				tile.position = _tile_base[i]
				tile.rotation = Vector3.ZERO
				tile.scale = Vector3.ONE * 0.001
				tile.visible = true
				_set_tile_alpha(i, 1.0)
			_play("hum", -6.0)
		State.IDLE:
			for i in _tiles.size():
				_tiles[i].scale = Vector3.ONE
				_tile_mats[i].emission_energy_multiplier = 0.0
			_edge_mat.emission_energy_multiplier = EDGE_GLOW
			_set_solid(true)
			rebuilt.emit()


func _update_primed(delta: float) -> void:
	var delay := maxf(Tuning.CRUMBLE_DELAY, 0.001)
	var k := clampf(_t / delay, 0.0, 1.0)
	var amp := Tuning.CRUMBLE_SHAKE_AMP * k
	for i in _tiles.size():
		var j := Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.5, 0.5), _rng.randf_range(-1.0, 1.0))
		_tiles[i].position = _tile_base[i] + j * amp
	_blink_phase += delta * lerpf(BLINK_HZ_START, BLINK_HZ_END, k * k)
	var on := fmod(_blink_phase, 1.0) < 0.5
	_edge_mat.emission_energy_multiplier = EDGE_GLOW * (1.6 if on else 0.15)
	if _t >= Tuning.CRUMBLE_DELAY:
		_enter(State.FALLING)


func _update_falling() -> void:
	var dur := maxf(Tuning.CRUMBLE_FALL_TIME, 0.001)
	var k := clampf(_t / dur, 0.0, 1.0)
	var drop := Tuning.CRUMBLE_FALL_DIST * k * k  # ease-in, like gravity
	for i in _tiles.size():
		var tile := _tiles[i]
		tile.position = _tile_base[i] + Vector3.DOWN * drop
		tile.rotation = _tile_tilt[i] * k
		_set_tile_alpha(i, 1.0 - k)
	if _t >= Tuning.CRUMBLE_FALL_TIME:
		_enter(State.GONE)


func _update_rebuilding() -> void:
	var dur := maxf(Tuning.CRUMBLE_REBUILD_TIME, 0.001)
	var k := clampf(_t / dur, 0.0, 1.0)
	var s := maxf(k * (2.0 - k), 0.001)  # ease-out
	for i in _tiles.size():
		_tiles[i].scale = Vector3.ONE * s
		_tile_mats[i].emission_energy_multiplier = FLASH_GLOW * (1.0 - k)
	_edge_mat.emission_energy_multiplier = EDGE_GLOW * (1.0 + FLASH_GLOW * (1.0 - k))
	# Collision only comes back when nobody is standing inside the footprint.
	if _t >= Tuning.CRUMBLE_REBUILD_TIME and sensor_bodies().is_empty():
		_enter(State.IDLE)


func _set_solid(on: bool) -> void:
	_solid = on
	if _body != null:
		_body.collision_layer = SOLID_LAYER if on else 0
	if _col != null:
		_col.set_deferred("disabled", not on)


func _set_tile_alpha(i: int, a: float) -> void:
	var m := _tile_mats[i]
	if a >= 0.999:
		m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	else:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = clampf(a, 0.0, 1.0)


func _spawn_debris() -> void:
	if not is_inside_tree():
		return
	var count := maxi(Tuning.CRUMBLE_DEBRIS_COUNT, 0)
	for n in count:
		var bm := BoxMesh.new()
		var s := DEBRIS_SIZE * _rng.randf_range(0.6, 1.4)
		bm.size = Vector3(s, s, s)
		var cube := MeshInstance3D.new()
		cube.name = "Debris%d" % n
		cube.mesh = bm
		cube.material_override = _debris_mat
		cube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var start := Vector3(_rng.randf_range(-0.45, 0.45) * size.x, -size.y * 0.5,
			_rng.randf_range(-0.45, 0.45) * size.z)
		cube.position = start
		add_child(cube)
		var tw := cube.create_tween()
		tw.set_parallel(true)
		var end := start + Vector3(_rng.randf_range(-0.8, 0.8), -Tuning.CRUMBLE_FALL_DIST * 0.8, _rng.randf_range(-0.8, 0.8))
		tw.tween_property(cube, "position", end, DEBRIS_LIFETIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(cube, "rotation", Vector3(_rng.randf_range(-6.0, 6.0), _rng.randf_range(-6.0, 6.0), 0.0), DEBRIS_LIFETIME)
		get_tree().create_timer(DEBRIS_LIFETIME).timeout.connect(cube.queue_free)
