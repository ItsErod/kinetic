## Pure library of PCM synth primitives. Include via preload or static calls.
extends RefCounted

const RATE := 22050
const PI := 3.141592653589793

static func noise_burst(duration: float, lowpass_hz: float, decay: float, seed: int = 1) -> AudioStreamWAV:
	var n := int(maxf(duration, 0.001) * float(RATE))
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var alpha := 1.0 - exp(-2.0 * PI * lowpass_hz / float(RATE))
	var prev := 0.0
	for i in n:
		var white := rng.randf_range(-1.0, 1.0)
		prev += alpha * (white - prev)
		var env := pow(1.0 - float(i) / float(n), decay)
		data.encode_s16(i * 2, int(clampf(prev * env, -1.0, 1.0) * 32767.0))
	return _wav(data, n)


static func thump(freq_start: float, freq_end: float, duration: float, decay: float) -> AudioStreamWAV:
	var n := int(maxf(duration, 0.001) * float(RATE))
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in n:
		var t := float(i) / float(n)
		var f := lerpf(freq_start, freq_end, t)
		phase += 2.0 * PI * f / float(RATE)
		var env := pow(1.0 - t, decay)
		data.encode_s16(i * 2, int(clampf(sin(phase) * env, -1.0, 1.0) * 32767.0))
	return _wav(data, n)


static func click(duration: float = 0.02, freq: float = 3000.0) -> AudioStreamWAV:
	var n := int(maxf(duration, 0.001) * float(RATE))
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in n:
		phase += 2.0 * PI * freq / float(RATE)
		var env := pow(1.0 - float(i) / float(n), 2.0)
		data.encode_s16(i * 2, int(clampf(sin(phase) * env, -1.0, 1.0) * 32767.0))
	return _wav(data, n)


static func gunshot(power: float = 1.0, seed: int = 1) -> AudioStreamWAV:
	var crack := noise_burst(0.05, 6000.0, 3.0, seed)
	var boom := thump(180.0, 40.0, 0.18, 2.0)
	var tail := noise_burst(0.12, 1200.0, 2.0, seed + 7)
	var streams := [crack, boom, tail]
	var offsets := [0.0, 0.0, 0.04]
	var mixed := mix(streams, offsets)
	return _scale(mixed, power)


static func whoosh(duration: float, low_hz: float, high_hz: float) -> AudioStreamWAV:
	var n := int(maxf(duration, 0.001) * float(RATE))
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var alpha := 1.0 - exp(-2.0 * PI * low_hz / float(RATE))
	var prev := 0.0
	for i in n:
		var t := float(i) / float(n)
		var white := rng.randf_range(-1.0, 1.0)
		prev += alpha * (white - prev)
		var env := sin(PI * t)
		data.encode_s16(i * 2, int(clampf(prev * env, -1.0, 1.0) * 32767.0))
	return _wav(data, n)


static func footstep(hardness: float, seed: int = 1) -> AudioStreamWAV:
	var h := clampf(hardness, 0.0, 1.0)
	var lp := lerpf(800.0, 4000.0, h)
	var decay := lerpf(1.5, 3.0, h)
	var noise := noise_burst(0.08, lp, decay, seed)
	var th := thump(lerpf(60.0, 120.0, h), 30.0, 0.06, 2.0)
	var streams := [noise, th]
	var offsets := [0.0, 0.0]
	return mix(streams, offsets)


static func mix(streams: Array, offsets: Array) -> AudioStreamWAV:
	var max_len := 0
	for s in streams:
		if s is AudioStreamWAV:
			max_len = maxi(max_len, s.data.size() / 2)
	var data := PackedByteArray()
	data.resize(max_len * 2)
	for i in max_len:
		var acc := 0.0
		for j in streams.size():
			var s = streams[j]
			if not (s is AudioStreamWAV):
				continue
			var off := 0
			if j < offsets.size():
				off = int(offsets[j] * float(RATE))
			var idx := i - off
			if idx >= 0 and idx < s.data.size() / 2:
				acc += s.data.decode_s16(idx * 2) / 32767.0
		data.encode_s16(i * 2, int(clampf(acc, -1.0, 1.0) * 32767.0))
	return _wav(data, max_len)


static func loopify(s: AudioStreamWAV) -> AudioStreamWAV:
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = s.data.size() / 2
	return s


static func peak(s: AudioStreamWAV) -> float:
	var max_v := 0.0
	for i in range(0, s.data.size(), 2):
		var v := absf(s.data.decode_s16(i) / 32767.0)
		max_v = maxf(max_v, v)
	return max_v


static func self_test() -> bool:
	var tests := [
		noise_burst(0.1, 2000.0, 2.0, 1),
		thump(200.0, 50.0, 0.1, 2.0),
		click(0.02, 3000.0),
		gunshot(1.0, 1),
		whoosh(0.2, 500.0, 2000.0),
		footstep(0.5, 1),
	]
	for s in tests:
		if s == null or s.data.is_empty():
			return false
		var p := peak(s)
		if p <= 0.05 or p >= 1.0:
			return false
	return true


static func _wav(data: PackedByteArray, length: int) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	w.length = length
	return w


static func _scale(s: AudioStreamWAV, amount: float) -> AudioStreamWAV:
	var n := s.data.size() / 2
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var v := s.data.decode_s16(i * 2) / 32767.0 * amount
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	return _wav(data, n)
