extends Node3D
## Procedural hub ambience. Room accents share the local generator, leaving
## four independent players for sounds beyond the walls.

enum Bed { WIND, HISS, HANGAR, ARMORY, LOCKER, BRIEFING, RANGE, LOUNGE }
enum Strike { CLANG, THUD, PIPE, HAMMER }

const RATE := 22050
const BUFFER_SECONDS := 0.25
const CHUNK := 1024
const CONTROL_FRAMES := 256
const ROOM_UNIT := 6.0
const ROOM_DISTANCE := 40.0
const FAR_UNIT := 36.0
const FAR_DISTANCE := 120.0
const PERIMETER := 66.0
const FAR_HEIGHT := 6.0
const POOL_SIZE := 4
const FAR_DB := -14.0
const FAR_INTERVAL := Vector2(12.0, 30.0)
const LEVELS := [-16.0, -30.0, -19.0, -21.0, -22.0, -20.0, -24.0, -30.0]
const POSITIONS := [
	Vector3.ZERO, Vector3.ZERO, Vector3(0, 6, 14), Vector3(50, 3, 12),
	Vector3(-50, 3, -41), Vector3(-50, 3, -16), Vector3(0, 5, 44), Vector3(-49, 2, 13),
]

const WIND_HZ := 400.0
const HISS_HZ := 2000.0
const WIND_LFO := 0.07
const GUST_SECONDS := 6.0
const FAN_HZ := 740.0
const HUM_HZ := 50.0
const BEAT_HZ := 50.3
const HARMONIC_HZ := 100.0
const PROJECTOR_HZ := 176.0
const BUZZ_HZ := 120.0
const TV_LOW := 280.0
const TV_HIGH := 1350.0
const AIR_SECONDS := 3
# Ten seconds contains whole cycles of both mains frequencies.
const HUM_SECONDS := 10
const ROOM_OFFSET := 1.713
const DROP_SECONDS := 0.12
const SYLLABLE_SECONDS := 0.19
const PHRASE_HZ := 0.31
# Period and jitter. Consecutive gusts are 30 +/- 10 seconds apart.
const GUST := Vector2(30.0, 10.0)
const FLICKER := Vector2(2.6, 2.2)
const SYLLABLE := Vector2(0.28, 0.16)
const RATTLE := Vector2(18.0, 9.0)
const PAPER := Vector2(34.0, 16.0)
const THUMP := Vector2(23.0, 10.0)
const ACCENT_SECONDS := 0.72
const RATTLE_HZ := Vector2(380.0, 612.0)
const RATTLE_SPACING := 0.115
const PAPER_HZ := 2400.0
const THUMP_HZ := 65.0
const STRIKE_LENGTH := [1.35, 1.0, 2.8, 1.6]
const CLANG_HZ := Vector3(180.0, 279.0, 420.0)
const PIPE_HZ := Vector2(70.0, 55.0)
const HAMMER_HZ := Vector2(146.0, 318.0)
const ECHO_DELAY := 0.29
const ONSET_HZ := 850.0
const RATTLE_DECAY := 36.0
const FOLD_HZ := 4.0
const HAMMER_DECAY := 9.0
const CLANG_DECAY := 4.5
const ONSET_DECAY := 38.0
const THUD_RISE := 24.0
const THUD_DECAY := 6.0
const MUTE_DB := -100.0
# Linear mix coefficients, before each emitter's volume and attenuation.
const HUM_MIX := Vector4(0.23, 0.13, 0.12, 0.30)
const PROJECTOR_MIX := Vector2(0.16, 0.08)
const BUZZ_MIX := Vector3(0.30, 0.11, 0.05)
const RATTLE_GAIN := 0.21
const FOLD_GAIN := Vector2(0.5, 0.4)
const THUMP_GAIN := 0.48
const WIND_GAIN := Vector2(0.66, 0.26)
const HISS_GAIN := Vector2(0.12, 0.75)
const PHRASE_GAIN := Vector2(0.56, 0.40)
const HAMMER_MIX := Vector2(0.44, 0.29)
const ECHO_GAIN := Vector2(0.42, 0.18)
const CLANG_MIX := Vector4(0.35, 0.26, 0.19, 0.20)
const THUD_MIX := Vector2(0.85, 0.15)
const PIPE_GAIN := 0.55
const PCM_PEAK := 32767.0

class Channel:
	var player: Node
	var playback: AudioStreamGeneratorPlayback
	var loop: PackedVector2Array
	var accent: PackedFloat32Array
	var cursor := 0

var _channels: Array[Channel] = []
var _pool: Array[AudioStreamPlayer3D] = []
var _clips: Array[AudioStreamWAV] = []
var _rng := RandomNumberGenerator.new()
var _next_strike := 0.0
var _pool_index := 0
var _scale := 1.0


func _ready() -> void:
	add_to_group("hub_ambient_sound")
	if DisplayServer.get_name() == "headless":
		set_process(false)
		print("HUB_AMBIENT_SOUND skipped: headless")
		return

	_rng.randomize()
	_build_beds()
	for kind in Strike.size():
		_clips.append(_make_clip(kind))
	for i in POOL_SIZE:
		_pool.append(_spatial(Vector3.ZERO, FAR_UNIT, FAR_DISTANCE))
	set_master_scale(_scale)
	_schedule_strike()
	# Finish baking all clips before starting the audio clock.
	for channel in _channels:
		if _can_play(channel.player):
			channel.player.play()
	_fill()
	print("HUB_AMBIENT_SOUND emitters=%d layers=5" % get_child_count())


func _spatial(pos: Vector3, unit: float, distance: float) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.position = pos
	player.unit_size = unit
	player.max_distance = distance
	player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	add_child(player)
	if AudioServer.get_bus_index("Ambience") >= 0:
		player.bus = &"Ambience"
	return player


func _build_beds() -> void:
	var machinery := _machinery()
	for kind in Bed.size():
		var channel := Channel.new()
		if kind < Bed.HANGAR:
			var air := AudioStreamPlayer.new()
			add_child(air)
			if AudioServer.get_bus_index("Ambience") >= 0:
				air.bus = &"Ambience"
			channel.player = air
		else:
			channel.player = _spatial(POSITIONS[kind], ROOM_UNIT, ROOM_DISTANCE)
		if kind >= Bed.HANGAR and kind <= Bed.BRIEFING:
			channel.loop = machinery
			channel.cursor = int((kind - Bed.HANGAR) * ROOM_OFFSET * RATE)
			if kind == Bed.BRIEFING:
				channel.loop = _with_projector(machinery)
		else:
			channel.loop = _air_or_light(kind)
		if kind in [Bed.ARMORY, Bed.BRIEFING, Bed.RANGE]:
			channel.accent = _accent(kind)
		var generator := AudioStreamGenerator.new()
		generator.mix_rate = RATE
		generator.buffer_length = BUFFER_SECONDS
		channel.player.stream = generator
		channel.player.volume_db = _level(LEVELS[kind])
		_channels.append(channel)


func _can_play(player: Node) -> bool:
	return is_instance_valid(player) and player.is_inside_tree() and player.stream != null \
		and DisplayServer.get_name() != "headless" and AudioServer.get_bus_count() > 0


func _level(base_db: float) -> float:
	return base_db + linear_to_db(_scale) if _scale > 0.0 else MUTE_DB


func set_master_scale(v: float) -> void:
	_scale = clampf(v, 0.0, 1.0)
	for kind in _channels.size():
		var player := _channels[kind].player
		if is_instance_valid(player):
			player.volume_db = _level(LEVELS[kind])
	for player in _pool:
		if is_instance_valid(player):
			player.volume_db = _level(FAR_DB)


func _schedule_strike() -> void:
	_next_strike = _rng.randf_range(FAR_INTERVAL.x, FAR_INTERVAL.y)


func _play_strike() -> void:
	if _pool.is_empty() or _clips.is_empty() or _scale <= 0.0:
		return
	var player := _pool[_pool_index]
	_pool_index = (_pool_index + 1) % _pool.size()
	if not is_instance_valid(player):
		return
	var along := _rng.randf_range(-PERIMETER, PERIMETER)
	var side := _rng.randi_range(0, 3)
	player.position = Vector3(along, FAR_HEIGHT, PERIMETER).rotated(Vector3.UP, side * TAU / 4.0)
	player.stream = _clips[_rng.randi_range(0, _clips.size() - 1)]
	if _can_play(player):
		player.play()


func _process(delta: float) -> void:
	_next_strike -= delta
	if _next_strike <= 0.0:
		_play_strike()
		_schedule_strike()
	_fill()


func _fill() -> void:
	for kind in _channels.size():
		var channel := _channels[kind]
		# Spatial players may only acquire a playback on the next physics tick.
		if channel.playback == null:
			if not is_instance_valid(channel.player) or not channel.player.has_stream_playback():
				continue
			channel.playback = channel.player.get_stream_playback() as AudioStreamGeneratorPlayback
			if channel.playback == null:
				continue
		var available := channel.playback.get_frames_available()
		var remaining := mini(available, CHUNK)
		while remaining > 0:
			var count := mini(remaining, CONTROL_FRAMES)
			var frames := _render(kind, channel.loop, channel.accent, channel.cursor, count)
			if not channel.playback.push_buffer(frames):
				break
			channel.cursor += count
			remaining -= count


# All synthesis below uses local state only. The same cursor always produces
# the same audio, including when a buffer boundary cuts through a transient.
static func _noise(seed_value: int, count: int, cutoff: float, low: float = 0.0) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var samples := PackedFloat32Array()
	samples.resize(count)
	var alpha := 1.0 - exp(-TAU * cutoff / RATE)
	var beta := 1.0 - exp(-TAU * low / RATE)
	var filtered := 0.0
	var bass := 0.0
	for i in count:
		filtered += alpha * (rng.randf_range(-1.0, 1.0) - filtered)
		bass += beta * (filtered - bass)
		samples[i] = filtered - bass
	return samples


static func _machinery() -> PackedVector2Array:
	var fan := _noise(71, RATE * AIR_SECONDS, FAN_HZ)
	var frames := PackedVector2Array()
	frames.resize(RATE * HUM_SECONDS)
	for i in frames.size():
		var phase := TAU * i / RATE
		var hum := HUM_MIX.x * sin(phase * HUM_HZ) + HUM_MIX.y * sin(phase * BEAT_HZ)
		var sample := hum + HUM_MIX.z * sin(phase * HARMONIC_HZ) + HUM_MIX.w * fan[i % fan.size()]
		frames[i] = Vector2(sample, sample)
	return frames


static func _with_projector(source: PackedVector2Array) -> PackedVector2Array:
	var frames := source.duplicate()
	var whir := _noise(82, RATE, HISS_HZ)
	for i in RATE:
		whir[i] = PROJECTOR_MIX.x * whir[i] + PROJECTOR_MIX.y * sin(TAU * PROJECTOR_HZ * i / RATE)
	for i in frames.size():
		var sample := whir[i % RATE]
		frames[i] += Vector2(sample, sample)
	return frames


static func _air_or_light(kind: int) -> PackedVector2Array:
	var frames := PackedVector2Array()
	if kind == Bed.RANGE:
		frames.resize(RATE)
		for i in RATE:
			var phase := TAU * BUZZ_HZ * i / RATE
			var buzz := BUZZ_MIX.x * sin(phase) + BUZZ_MIX.y * sin(phase * 3.0) + BUZZ_MIX.z * sin(phase * 5.0)
			frames[i] = Vector2(buzz, buzz)
		return frames
	var cutoff := WIND_HZ if kind == Bed.WIND else HISS_HZ
	var low := 0.0
	if kind == Bed.LOUNGE:
		cutoff = TV_HIGH
		low = TV_LOW
	var left := _noise(17 + kind, RATE * AIR_SECONDS, cutoff, low)
	var right := left if kind == Bed.LOUNGE else _noise(39 + kind, left.size(), cutoff)
	frames.resize(left.size())
	for i in frames.size():
		frames[i] = Vector2(left[i], right[i])
	return frames


static func _accent(kind: int) -> PackedFloat32Array:
	var samples := PackedFloat32Array()
	if kind == Bed.BRIEFING:
		samples = _noise(92, int(RATE * ACCENT_SECONDS), PAPER_HZ)
	else:
		samples.resize(int(RATE * ACCENT_SECONDS))
	for i in samples.size():
		var t := float(i) / RATE
		var window := sin(PI * t / ACCENT_SECONDS)
		match kind:
			Bed.ARMORY:
				var age := fmod(t, RATTLE_SPACING)
				var ring := sin(TAU * RATTLE_HZ.x * age) + sin(TAU * RATTLE_HZ.y * age)
				samples[i] = RATTLE_GAIN * ring * exp(-RATTLE_DECAY * age) * window
			Bed.BRIEFING:
				var folds := FOLD_GAIN.x + FOLD_GAIN.y * sin(TAU * FOLD_HZ * t)
				samples[i] *= folds * window * window
			Bed.RANGE:
				# Soft, rounded pressure swell with no noise attack.
				samples[i] = THUMP_GAIN * sin(TAU * THUMP_HZ * t) * window * window
	return samples


static func _jitter(slot: int) -> float:
	# Mix distant integer keys so successive intervals do not form a ramp.
	return float(hash(slot * 2654435761)) / 4294967296.0 - 0.5


static func _age(t: float, interval: Vector2) -> float:
	var slot := floori(t / interval.x)
	var offset := interval.y * _jitter(slot)
	var age := t - (slot + 0.5) * interval.x - offset
	if age < 0.0:
		offset = interval.y * _jitter(slot - 1)
		age = t - (slot - 0.5) * interval.x - offset
	return age


static func _pulse(age: float, duration: float) -> float:
	if age >= duration:
		return 0.0
	var swell := sin(PI * age / duration)
	return swell * swell


static func _gain(kind: int, t: float) -> float:
	match kind:
		Bed.WIND:
			return WIND_GAIN.x + WIND_GAIN.y * sin(TAU * WIND_LFO * t)
		Bed.HISS:
			return HISS_GAIN.x + HISS_GAIN.y * _pulse(_age(t, GUST), GUST_SECONDS)
		Bed.RANGE:
			return 1.0 - _pulse(_age(t, FLICKER), DROP_SECONDS)
		Bed.LOUNGE:
			var phrase := PHRASE_GAIN.x + PHRASE_GAIN.y * sin(TAU * PHRASE_HZ * t)
			return phrase * _pulse(_age(t, SYLLABLE), SYLLABLE_SECONDS)
	return 1.0


static func _render(kind: int, loop: PackedVector2Array, accent: PackedFloat32Array,
		cursor: int, count: int) -> PackedVector2Array:
	var start := cursor % loop.size()
	var frames := loop.slice(start, mini(start + count, loop.size()))
	if frames.size() < count:
		frames.append_array(loop.slice(0, count - frames.size()))
	var t := float(cursor) / RATE
	if kind in [Bed.WIND, Bed.HISS, Bed.RANGE, Bed.LOUNGE]:
		var gain := _gain(kind, t)
		var step := (_gain(kind, float(cursor + count) / RATE) - gain) / count
		for i in count:
			frames[i] *= gain
			gain += step
	if not accent.is_empty():
		var interval := RATTLE if kind == Bed.ARMORY else PAPER
		if kind == Bed.RANGE:
			interval = THUMP
		var end := roundi(_age(float(cursor + count) / RATE, interval) * RATE)
		var first := end - count
		for i in range(maxi(0, -first), mini(count, accent.size() - first)):
			var sample := accent[first + i]
			frames[i] += Vector2(sample, sample)
	return frames


static func _hammer(t: float) -> float:
	if t < 0.0:
		return 0.0
	var ring := HAMMER_MIX.x * sin(TAU * HAMMER_HZ.x * t) + HAMMER_MIX.y * sin(TAU * HAMMER_HZ.y * t)
	return ring * exp(-HAMMER_DECAY * t)


static func _strike(kind: int, t: float, duration: float, noise: float) -> float:
	var phase := TAU * t
	match kind:
		Strike.CLANG:
			var metal := CLANG_MIX.x * sin(phase * CLANG_HZ.x) + CLANG_MIX.y * sin(phase * CLANG_HZ.y)
			metal += CLANG_MIX.z * sin(phase * CLANG_HZ.z)
			return metal * exp(-CLANG_DECAY * t) + CLANG_MIX.w * noise * exp(-ONSET_DECAY * t)
		Strike.THUD:
			var rise := 1.0 - exp(-THUD_RISE * t)
			return rise * exp(-THUD_DECAY * t) * (THUD_MIX.x * sin(phase * THUMP_HZ) + THUD_MIX.y * noise)
		Strike.PIPE:
			# Integrate the linear frequency ramp to keep the phase continuous.
			var mean_hz := lerpf(PIPE_HZ.x, PIPE_HZ.y, 0.5 * t / duration)
			return PIPE_GAIN * sin(phase * mean_hz) * _pulse(t, duration)
		Strike.HAMMER:
			return _hammer(t) + ECHO_GAIN.x * _hammer(t - ECHO_DELAY) + ECHO_GAIN.y * _hammer(t - 2.0 * ECHO_DELAY)
	return 0.0


static func _make_clip(kind: int) -> AudioStreamWAV:
	var duration: float = STRIKE_LENGTH[kind]
	var count := int(RATE * duration)
	var onset := PackedFloat32Array()
	if kind in [Strike.CLANG, Strike.THUD]:
		onset = _noise(106 + kind, count, ONSET_HZ)
	else:
		onset.resize(count)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in count:
		var sample := _strike(kind, float(i) / RATE, duration, onset[i])
		bytes.encode_s16(i * 2, roundi(clampf(sample, -1.0, 1.0) * PCM_PEAK))
	var clip := AudioStreamWAV.new()
	clip.mix_rate = RATE
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.stereo = false
	clip.data = bytes
	return clip


static func self_test() -> bool:
	var root := Node3D.new()
	var part := new()
	root.add_child(part)
	if DisplayServer.get_name() == "headless":
		part._ready()
	var ok := part.get_child_count() == 0
	if DisplayServer.get_name() == "headless":
		ok = ok and part.is_in_group("hub_ambient_sound") and not part.is_processing()
	root.free()
	var machinery := _machinery()
	for kind in Bed.size():
		var loop := machinery
		var accent := PackedFloat32Array()
		if kind in [Bed.WIND, Bed.HISS, Bed.RANGE, Bed.LOUNGE]:
			loop = _air_or_light(kind)
		if kind == Bed.BRIEFING:
			loop = _with_projector(machinery)
		if kind in [Bed.ARMORY, Bed.BRIEFING, Bed.RANGE]:
			accent = _accent(kind)
			var interval := RATTLE if kind == Bed.ARMORY else PAPER
			if kind == Bed.RANGE:
				interval = THUMP
			var middle := 0.5 * interval.x + _jitter(0) * interval.y + 0.5 * ACCENT_SECONDS
			var cursor := roundi(middle * RATE)
			var mixed := _render(kind, loop, accent, cursor, CONTROL_FRAMES)
			ok = ok and mixed != _render(kind, loop, PackedFloat32Array(), cursor, CONTROL_FRAMES)
		var start := loop.size() - CONTROL_FRAMES
		if kind == Bed.LOUNGE:
			start = int((0.5 * SYLLABLE.x + _jitter(0) * SYLLABLE.y) * RATE)
		var frames := _render(kind, loop, accent, start, CHUNK)
		ok = ok and frames.size() == CHUNK
		var peak := 0.0
		for frame in frames:
			ok = ok and frame.is_finite()
			peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
		ok = ok and peak <= 1.0 and peak > 0.0
	for kind in Strike.size():
		var clip := _make_clip(kind)
		var data := clip.data
		ok = ok and data.size() == int(RATE * STRIKE_LENGTH[kind]) * 2
		ok = ok and not clip.stereo and clip.mix_rate == RATE
		var audible := false
		for i in range(0, data.size(), 2):
			if data.decode_s16(i) != 0:
				audible = true
				break
		ok = ok and audible
	return ok
