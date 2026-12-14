extends Node
## Procedural audio: gunshot, reload clicks, footsteps, landing thump, rain bed and thunder.
## Every sample is generated once at startup as 16-bit mono PCM in an AudioStreamWAV.
## Sound pass 2: carbine shot (crack + thump + short tail, sfx_recipes recipe synthesised locally),
## room reverb on the SFX bus, shorter tail outdoors when "reverb_zone" triggers exist,
## positional enemy bot shots, and the bus mix (SFX -4, Ambient -12, UI -8).
## Footsteps and landings are skipped when a "footsteps" or "movement_sfx" node owns them.

const MIX_RATE := 22050
const GUN_VOICES := 4
const STEP_VOICES := 2
const BOT_VOICES := 6
const BUSES_PATH := "res://scripts/audio/audio_buses.gd"
const MIX_DB := {"SFX": -4.0, "Ambient": -12.0, "Ambience": -12.0, "UI": -8.0}
const ROOM_SIZE := 0.35
const ROOM_WET := 0.18
const BOT_UNIT_SIZE := 14.0
const BOT_MAX_DISTANCE := 80.0

var _rng := RandomNumberGenerator.new()

var _snd_shot: AudioStreamWAV
var _shots_room: Array = []
var _shots_outdoor: Array = []
var _snd_bot_shot: AudioStreamWAV
var _snd_click_a: AudioStreamWAV
var _snd_click_b: AudioStreamWAV
var _snd_steps: Array = []
var _snd_land: AudioStreamWAV
var _snd_rain: AudioStreamWAV
var _snd_thunder: AudioStreamWAV

var _gun_players: Array = []
var _gun_voice := 0
var _bot_players: Array = []
var _bot_voice := 0
var _bot_ammo: Dictionary = {}
var _bot_scan := 0.0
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
	_setup_buses()
	_do_footsteps = not _footsteps_wired()
	_build_samples()
	_build_players()
	_reroute_part_players()
	_thunder_timer = _rng.randf_range(12.0, 30.0)


func _movement_owned() -> bool:
	return get_tree().get_first_node_in_group("footsteps") != null \
		or get_tree().get_first_node_in_group("movement_sfx") != null


func _footsteps_wired() -> bool:
	if _movement_owned():
		return true
	var main_script = null
	var p := get_parent()
	if p != null:
		main_script = p.get_script()
	if main_script != null:
		var consts: Dictionary = main_script.get_script_constant_map()
		if consts.has("PARTS"):
			for path in consts["PARTS"]:
				var sp := str(path)
				if sp == "res://scripts/audio/footstep_audio.gd" or sp == "res://scripts/audio/movement_sfx.gd":
					if ResourceLoader.exists(sp):
						return true
	return false


func _bus(primary: String, alt: String = "") -> StringName:
	if AudioServer.get_bus_index(primary) != -1:
		return StringName(primary)
	if alt != "" and AudioServer.get_bus_index(alt) != -1:
		return StringName(alt)
	return &"Master"


# ---------------------------------------------------------------- buses and mix

func _setup_buses() -> void:
	var buses_script: Script = null
	if ResourceLoader.exists(BUSES_PATH):
		buses_script = load(BUSES_PATH)
	if buses_script != null and buses_script.has_method("ensure"):
		buses_script.call("ensure")
	else:
		for bus_name in ["SFX", "Ambient", "UI"]:
			_add_bus(bus_name)
	if AudioServer.get_bus_index("Ambient") == -1 and AudioServer.get_bus_index("Ambience") == -1:
		_add_bus("Ambient")
	_apply_mix(buses_script)
	_setup_room_reverb()


func _add_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, &"Master")


func _apply_mix(buses_script: Script) -> void:
	# Master stays at 0 dB and is owned by the settings menus. Only buses still at their
	# untouched 0 dB default get the mix, so saved user volumes are never overwritten.
	for bus_name in MIX_DB:
		var idx := AudioServer.get_bus_index(bus_name)
		if idx == -1 or not is_zero_approx(AudioServer.get_bus_volume_db(idx)):
			continue
		var db: float = MIX_DB[bus_name]
		if buses_script != null and buses_script.has_method("set_volume"):
			buses_script.call("set_volume", bus_name, db_to_linear(db))
		else:
			AudioServer.set_bus_volume_db(idx, db)


func _room_reverb() -> AudioEffectReverb:
	var idx := AudioServer.get_bus_index("SFX")
	if idx == -1:
		return null
	for i in AudioServer.get_bus_effect_count(idx):
		var fx := AudioServer.get_bus_effect(idx, i)
		if fx is AudioEffectReverb:
			return fx
	return null


func _setup_room_reverb() -> void:
	var idx := AudioServer.get_bus_index("SFX")
	if idx == -1 or _room_reverb() != null:
		return
	var rv := AudioEffectReverb.new()
	rv.room_size = ROOM_SIZE
	rv.wet = ROOM_WET
	rv.dry = 1.0
	rv.damping = 0.5
	# Ahead of any limiter so the limiter catches the reverb too.
	AudioServer.add_bus_effect(idx, rv, 0)


func _reroute_part_players() -> void:
	# Parts that ran before the buses existed fell back to Master; move them onto the mix.
	var routes := {"movement_sfx": "SFX", "hit_feedback_sfx": "SFX", "footsteps": "SFX", "ui_sounds": "UI"}
	for group in routes:
		var target: String = routes[group]
		if AudioServer.get_bus_index(target) == -1:
			continue
		for n in get_tree().get_nodes_in_group(group):
			for c in n.get_children():
				if (c is AudioStreamPlayer or c is AudioStreamPlayer3D) and c.bus == &"Master":
					c.bus = StringName(target)


## True when reverb_zone triggers exist and the player is in none of them (or in an "outdoor" one).
func _is_outdoors() -> bool:
	var zones := get_tree().get_nodes_in_group("reverb_zone")
	if zones.is_empty():
		return false
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl == null:
		return false
	for zn in zones:
		var area := zn as Area3D
		if area == null or not area.is_inside_tree():
			continue
		if area.overlaps_body(pl):
			return str(area.get_meta("zone", "room")) == "outdoor"
	return true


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
	_build_carbine()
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


func _build_carbine() -> void:
	# Same crack / thump / tail recipe as sfx_recipes.gd, synthesised locally: on Godot 4.8 the
	# recipe library's _wav() assigns AudioStreamWAV.length (not a property) and errors on every call.
	for v in 3:
		_shots_room.append(_make_wav(_gen_carbine(0.24, 0.42)))
		_shots_outdoor.append(_make_wav(_gen_carbine(0.09, 0.22)))
	_snd_bot_shot = _make_wav(_gen_distant_shot())


## Sharp crack (bright noise + snap transient), low pitch-dropping thump, short low-passed tail.
func _gen_carbine(tail_len: float, tail_gain: float) -> PackedFloat32Array:
	var n := int(MIX_RATE * (0.03 + tail_len))
	var out := PackedFloat32Array()
	out.resize(n)
	var crack_a := _lp_alpha(9500.0)
	var tail_a := _lp_alpha(1300.0)
	var crack_lp := 0.0
	var tail_lp := 0.0
	var phase := 0.0
	var snap_phase := 0.0
	var boom_n := MIX_RATE * 0.17
	var tail_start := MIX_RATE * 0.028
	for i in n:
		var t := float(i) / MIX_RATE
		crack_lp += crack_a * (_rng.randf_range(-1.0, 1.0) - crack_lp)
		var crack := crack_lp * pow(maxf(1.0 - t / 0.035, 0.0), 4.0) * 0.75
		snap_phase += TAU * 2400.0 / MIX_RATE
		var snap := sin(snap_phase) * pow(maxf(1.0 - t / 0.008, 0.0), 2.0) * 0.5
		var boom := 0.0
		if i < boom_n:
			var bt := float(i) / boom_n
			phase += TAU * lerpf(150.0, 42.0, bt) / MIX_RATE
			boom = sin(phase) * pow(1.0 - bt, 2.4) * 0.85
		var tail := 0.0
		if i >= tail_start:
			var tt := (float(i) - tail_start) / (MIX_RATE * tail_len)
			tail_lp += tail_a * (_rng.randf_range(-1.0, 1.0) - tail_lp)
			tail = tail_lp * pow(maxf(1.0 - tt, 0.0), 2.6) * tail_gain * 2.0
		out[i] = crack + snap + boom + tail
	return _normalize(out, 0.92)


## Bot shots heard at range: no crack sizzle, mostly thump and body.
func _gen_distant_shot() -> PackedFloat32Array:
	var n := int(MIX_RATE * 0.2)
	var out := PackedFloat32Array()
	out.resize(n)
	var a := _lp_alpha(1800.0)
	var lp := 0.0
	var phase := 0.0
	for i in n:
		var u := float(i) / n
		lp += a * (_rng.randf_range(-1.0, 1.0) - lp)
		phase += TAU * lerpf(120.0, 45.0, u) / MIX_RATE
		out[i] = (lp * 1.6 + sin(phase)) * pow(1.0 - u, 2.2)
	return _normalize(out, 0.8)


func _lp_alpha(hz: float) -> float:
	return 1.0 - exp(-TAU * hz / MIX_RATE)


func _normalize(buf: PackedFloat32Array, target: float) -> PackedFloat32Array:
	var pk := 0.0
	for v in buf:
		pk = maxf(pk, absf(v))
	if pk > 0.0001:
		var k := target / pk
		for i in buf.size():
			buf[i] *= k
	return buf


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
	for i in BOT_VOICES:
		var b := AudioStreamPlayer3D.new()
		b.bus = sfx_bus
		b.unit_size = BOT_UNIT_SIZE
		b.max_distance = BOT_MAX_DISTANCE
		b.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		b.max_db = 0.0
		b.volume_db = -10.0
		b.stream = _snd_bot_shot
		add_child(b)
		_bot_players.append(b)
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
	if _gun_players.is_empty() or stream == null:
		return
	var p: AudioStreamPlayer3D = _gun_players[_gun_voice]
	if p == null or not is_instance_valid(p):
		return
	_gun_voice = (_gun_voice + 1) % _gun_players.size()
	var cam := get_tree().get_first_node_in_group("player_camera") as Node3D
	if cam != null and cam.is_inside_tree():
		p.global_position = cam.global_position + (-cam.global_transform.basis.z) * 0.6
	p.stream = stream
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.play()


func _play_bot_shot(pos: Vector3) -> void:
	if _bot_players.is_empty() or _snd_bot_shot == null:
		return
	var b: AudioStreamPlayer3D = _bot_players[_bot_voice]
	_bot_voice = (_bot_voice + 1) % _bot_players.size()
	if b == null or not is_instance_valid(b) or not b.is_inside_tree():
		return
	b.global_position = pos
	b.stream = _snd_bot_shot
	b.volume_db = _rng.randf_range(-11.0, -9.0)
	b.pitch_scale = _rng.randf_range(0.92, 1.05)
	b.play()


func _play_carbine() -> void:
	var outdoors := _is_outdoors()
	var bank: Array = _shots_outdoor if outdoors else _shots_room
	if bank.is_empty():
		_play_gun_sound(_snd_shot, -4.0, _rng.randf_range(0.94, 1.06))
		return
	# Without the reverb_zones part owning the reverb, pull the room wet down outdoors.
	if get_tree().get_first_node_in_group("reverb_zones") == null:
		var rv := _room_reverb()
		if rv != null:
			rv.wet = ROOM_WET * (0.35 if outdoors else 1.0)
	_play_gun_sound(bank[_rng.randi() % bank.size()], -3.0, _rng.randf_range(0.96, 1.04))


func _play_step(stream: AudioStream, vol_db: float) -> void:
	if _step_players.is_empty() or stream == null:
		return
	var s: AudioStreamPlayer = _step_players[_step_voice]
	if s == null or not is_instance_valid(s):
		return
	_step_voice = (_step_voice + 1) % _step_players.size()
	s.stream = stream
	s.volume_db = vol_db
	s.pitch_scale = _rng.randf_range(0.9, 1.1)
	s.play()


# ---------------------------------------------------------------- per frame

func _process(delta: float) -> void:
	_update_gun()
	_update_bots(delta)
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
			_play_carbine()
		_last_ammo = ammo
	var rel_v = _gun.get("reloading")
	if rel_v != null:
		var rel := bool(rel_v)
		if rel and not _last_reloading:
			_play_gun_sound(_snd_click_a, -10.0, 1.0)
		elif not rel and _last_reloading:
			_play_gun_sound(_snd_click_b, -8.0, 1.0)
		_last_reloading = rel


func _update_bots(delta: float) -> void:
	_bot_scan -= delta
	if _bot_scan > 0.0:
		return
	_bot_scan = 0.03
	var seen := {}
	for bot in get_tree().get_nodes_in_group("bot"):
		var b3 := bot as Node3D
		if b3 == null or not b3.is_inside_tree():
			continue
		var brain := bot.get_node_or_null("Brain")
		if brain == null:
			continue
		var a = brain.get("ammo")
		if a == null:
			continue
		var id := bot.get_instance_id()
		seen[id] = true
		var ammo := int(a)
		if _bot_ammo.has(id) and ammo < int(_bot_ammo[id]):
			_play_bot_shot(b3.global_position + Vector3.UP * 1.4)
		_bot_ammo[id] = ammo
	for id in _bot_ammo.keys():
		if not seen.has(id):
			_bot_ammo.erase(id)


func _update_footsteps(delta: float) -> void:
	if _movement_owned():
		_do_footsteps = false
		return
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
	if _thunder_player == null:
		return
	_thunder_timer -= delta
	if _thunder_timer <= 0.0:
		_thunder_timer = _rng.randf_range(18.0, 45.0)
		_thunder_player.pitch_scale = _rng.randf_range(0.75, 1.1)
		_thunder_player.volume_db = _rng.randf_range(-16.0, -8.0)
		_thunder_player.play()
