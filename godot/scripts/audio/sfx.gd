extends Node
## Procedural audio: gunshot, reload clicks, footsteps, landing thump, rain bed and thunder.
## Every sample is generated once at startup as 16-bit mono PCM in an AudioStreamWAV.

const MIX_RATE := 22050
const GUN_VOICES := 4
const STEP_VOICES := 2

var _rng := RandomNumberGenerator.new()

var _snd_shot: AudioStreamWAV
var _snd_click_a: AudioStreamWAV
var _snd_click_b: AudioStreamWAV
var _snd_steps: Array = []
var _snd_land: AudioStreamWAV
var _snd_rain: AudioStreamWAV
var _snd_thunder: AudioStreamWAV

var _gun_players: Array = []
var _gun_voice := 0
var _step_players: Array = []
var _step_voice := 0
var _rain_player: AudioStreamPlayer
var _thunder_player: AudioStreamPlayer

var _gun: Node = null
var _last_ammo := -1
var _last_reloading := false

var _player: Node = null
var _do_footsteps := true
var _step_timer := 0.0
var _was_on_floor := true
var _prev_vy := 0.0

var _thunder_timer := 0.0


func _ready() -> void:
	add_to_group("sfx")
	_rng.randomize()
	_do_footsteps = not _footsteps_wired()
	_build_samples()
	_build_players()
	_thunder_timer = _rng.randf_range(12.0, 30.0)


func _footsteps_wired() -> bool:
	if get_tree().get_first_node_in_group("footsteps") != null:
		return true
	var main_script = null
	var p := get_parent()
	if p != null:
		main_script = p.get_script()
	if main_script != null:
		var consts: Dictionary = main_script.get_script_constant_map()
		if consts.has("PARTS"):
			for path in consts["PARTS"]:
				if str(path) == "res://scripts/audio/footstep_audio.gd":
					return true
	return false


func _bus(primary: String, alt: String = "") -> StringName:
	if AudioServer.get_bus_index(primary) != -1:
		return StringName(primary)
	if alt != "" and AudioServer.get_bus_index(alt) != -1:
		return StringName(alt)
	return &"Master"


# ---------------------------------------------------------------- sample generation

func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var v := clampf(samples[i], -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


func _build_samples() -> void:
	_snd_shot = _make_wav(_gen_shot())
	_snd_click_a = _make_wav(_gen_click(3200.0, 0.035))
	_snd_click_b = _make_wav(_gen_click(2100.0, 0.05))
	for i in 3:
		_snd_steps.append(_make_wav(_gen_step()))
	_snd_land = _make_wav(_gen_land())
	_snd_rain = _make_wav(_gen_rain(), true)
	_snd_thunder = _make_wav(_gen_thunder())


func _gen_shot() -> PackedFloat32Array:
	var n := int(MIX_RATE * 0.32)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var phase := 0.0
	for i in n:
		var t := float(i) / MIX_RATE
		var noise := _rng.randf_range(-1.0, 1.0)
		lp += (noise - lp) * 0.35
		var crack := noise * exp(-t * 90.0) * 0.6
		var body := lp * exp(-t * 22.0) * 0.8
		var freq := 55.0 + 90.0 * exp(-t * 30.0)
		phase += TAU * freq / MIX_RATE
		var thump := sin(phase) * exp(-t * 16.0) * 0.9
		out[i] = (crack + body + thump) * 0.8
	return out


func _gen_click(freq: float, length: float) -> PackedFloat32Array:
	var n := int(MIX_RATE * length)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / MIX_RATE
		var env := exp(-t * 140.0)
		var tone := sin(TAU * freq * t) * 0.5 + sin(TAU * freq * 1.73 * t) * 0.25
		out[i] = (tone + _rng.randf_range(-1.0, 1.0) * 0.5) * env * 0.7
	return out


func _gen_step() -> PackedFloat32Array:
	var n := int(MIX_RATE * 0.12)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var cutoff := _rng.randf_range(0.12, 0.2)
	for i in n:
		var t := float(i) / MIX_RATE
		lp += (_rng.randf_range(-1.0, 1.0) - lp) * cutoff
		var env := minf(t * 400.0, 1.0) * exp(-t * 38.0)
		out[i] = lp * env * 1.4
	return out


func _gen_land() -> PackedFloat32Array:
	var n := int(MIX_RATE * 0.25)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var phase := 0.0
	for i in n:
		var t := float(i) / MIX_RATE
		lp += (_rng.randf_range(-1.0, 1.0) - lp) * 0.1
		phase += TAU * (45.0 + 40.0 * exp(-t * 25.0)) / MIX_RATE
		out[i] = (sin(phase) * 0.8 + lp * 0.9) * exp(-t * 18.0)
	return out


func _gen_rain() -> PackedFloat32Array:
	# Two seconds of filtered noise with sparse droplet ticks, crossfaded at the seam.
	var n := MIX_RATE * 2
	var out := PackedFloat32Array()
	out.resize(n)
	var lp1 := 0.0
	var lp2 := 0.0
	var hp_prev := 0.0
	for i in n:
		var noise := _rng.randf_range(-1.0, 1.0)
		lp1 += (noise - lp1) * 0.45
		lp2 += (lp1 - lp2) * 0.45
		var hp := lp2 - hp_prev * 0.9
		hp_prev = lp2
		var v := hp * 0.35 + lp2 * 0.25
		if _rng.randf() < 0.004:
			v += _rng.randf_range(-0.3, 0.3)
		out[i] = v
	var fade := int(MIX_RATE * 0.2)
	for i in fade:
		var a := float(i) / fade
		out[i] = out[i] * a + out[n - fade + i] * (1.0 - a)
	out.resize(n - fade)
	return out


func _gen_thunder() -> PackedFloat32Array:
	var n := int(MIX_RATE * 4.0)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp1 := 0.0
	var lp2 := 0.0
	var rumble := 0.0
	for i in n:
		var t := float(i) / MIX_RATE
		lp1 += (_rng.randf_range(-1.0, 1.0) - lp1) * 0.02
		lp2 += (lp1 - lp2) * 0.04
		if _rng.randf() < 0.0004:
			rumble = _rng.randf_range(0.5, 1.0)
		rumble = maxf(rumble - 0.00004, 0.25)
		var env := minf(t * 2.5, 1.0) * exp(-t * 0.9)
		out[i] = lp2 * 14.0 * env * rumble
	return out


# ---------------------------------------------------------------- players

func _build_players() -> void:
	var sfx_bus := _bus("SFX")
	var amb_bus := _bus("Ambient", "Ambience")
	for i in GUN_VOICES:
		var p := AudioStreamPlayer3D.new()
		p.bus = sfx_bus
		p.unit_size = 6.0
		p.max_db = 3.0
		p.volume_db = -4.0
		add_child(p)
		_gun_players.append(p)
	for i in STEP_VOICES:
		var s := AudioStreamPlayer.new()
		s.bus = sfx_bus
		s.volume_db = -16.0
		add_child(s)
		_step_players.append(s)
	_rain_player = AudioStreamPlayer.new()
	_rain_player.bus = amb_bus
	_rain_player.stream = _snd_rain
	_rain_player.volume_db = -20.0
	add_child(_rain_player)
	_rain_player.play()
	_thunder_player = AudioStreamPlayer.new()
	_thunder_player.bus = amb_bus
	_thunder_player.stream = _snd_thunder
	_thunder_player.volume_db = -12.0
	add_child(_thunder_player)


func _play_gun_sound(stream: AudioStream, vol_db: float, pitch: float) -> void:
	var p: AudioStreamPlayer3D = _gun_players[_gun_voice]
	_gun_voice = (_gun_voice + 1) % _gun_players.size()
	var cam := get_tree().get_first_node_in_group("player_camera") as Node3D
	if cam != null and cam.is_inside_tree():
		p.global_position = cam.global_position + (-cam.global_transform.basis.z) * 0.6
	p.stream = stream
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.play()


func _play_step(stream: AudioStream, vol_db: float) -> void:
	var s: AudioStreamPlayer = _step_players[_step_voice]
	_step_voice = (_step_voice + 1) % _step_players.size()
	s.stream = stream
	s.volume_db = vol_db
	s.pitch_scale = _rng.randf_range(0.9, 1.1)
	s.play()


# ---------------------------------------------------------------- per frame

func _process(delta: float) -> void:
	_update_gun()
	if _do_footsteps:
		_update_footsteps(delta)
	_update_thunder(delta)


func _update_gun() -> void:
	if _gun == null or not is_instance_valid(_gun):
		_gun = get_tree().get_first_node_in_group("gun")
		if _gun == null:
			return
		var a = _gun.get("ammo")
		_last_ammo = int(a) if a != null else -1
		_last_reloading = bool(_gun.get("reloading")) if _gun.get("reloading") != null else false
		return
	var ammo_v = _gun.get("ammo")
	if ammo_v != null:
		var ammo := int(ammo_v)
		if _last_ammo >= 0 and ammo < _last_ammo:
			_play_gun_sound(_snd_shot, -4.0, _rng.randf_range(0.94, 1.06))
		_last_ammo = ammo
	var rel_v = _gun.get("reloading")
	if rel_v != null:
		var rel := bool(rel_v)
		if rel and not _last_reloading:
			_play_gun_sound(_snd_click_a, -10.0, 1.0)
		elif not rel and _last_reloading:
			_play_gun_sound(_snd_click_b, -8.0, 1.0)
		_last_reloading = rel


func _update_footsteps(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return
	var body := _player as CharacterBody3D
	if body == null:
		return
	var on_floor := body.is_on_floor()
	var v := body.velocity
	if on_floor and not _was_on_floor and _prev_vy < -3.0:
		var strength := clampf((-_prev_vy - 3.0) / 12.0, 0.0, 1.0)
		_play_step(_snd_land, lerpf(-14.0, -4.0, strength))
		_step_timer = 0.15
	_was_on_floor = on_floor
	_prev_vy = v.y
	var speed := Vector2(v.x, v.z).length()
	if not on_floor or speed < 1.0:
		_step_timer = minf(_step_timer, 0.1)
		return
	_step_timer -= delta
	if _step_timer <= 0.0:
		# Cadence: about 0.55 s at a walk down to about 0.24 s when sprinting.
		_step_timer = clampf(2.4 / speed, 0.24, 0.6)
		var vol := lerpf(-22.0, -12.0, clampf(speed / 10.0, 0.0, 1.0))
		_play_step(_snd_steps[_rng.randi() % _snd_steps.size()], vol)


func _update_thunder(delta: float) -> void:
	_thunder_timer -= delta
	if _thunder_timer <= 0.0:
		_thunder_timer = _rng.randf_range(18.0, 45.0)
		_thunder_player.pitch_scale = _rng.randf_range(0.75, 1.1)
		_thunder_player.volume_db = _rng.randf_range(-16.0, -8.0)
		_thunder_player.play()
