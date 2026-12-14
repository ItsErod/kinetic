## Child of root; group "movement_sfx". Procedural movement SFX, no audio files.

extends Node

const SR := 22050

var _pool: Array = []
var _bus := "Master"
var _sfx_recipes: GDScript = null
var _slide_on := false
var _wall_on := false
var _last_scan := -1.0

func _ready() -> void:
	add_to_group("movement_sfx")
	if AudioServer.get_bus_index("SFX") >= 0:
		_bus = "SFX"
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = _bus
		add_child(p)
		_pool.append(p)
	var path := "res://scripts/audio/sfx_recipes.gd"
	if ResourceLoader.exists(path):
		_sfx_recipes = load(path)
	_register()

func _register() -> void:
	for n in get_tree().get_nodes_in_group("game_events"):
		_wire(n)

func _wire(n: Node) -> void:
	for s in ["jumped", "landed", "slide_started", "slide_ended", "wall_run_started", "wall_run_ended", "mantle_started", "vault_started"]:
		if n.has_signal(s) and not n.is_signal_connected(s, _on_event):
			n.connect(s, _on_event)

func _process(dt: float) -> void:
	if _slide_on:
		_play("slide", 1.0)
	if _wall_on:
		_play("wall", 1.0)
	if Time.get_ticks_msec() / 1000.0 - _last_scan >= 1.0:
		_last_scan = Time.get_ticks_msec() / 1000.0
		_register()

func _on_event() -> void:
	var ev := get_tree().get_first_node_in_group("game_events")
	if ev == null:
		return
	var sig := ev.get_signal_list()
	# Fallback: rely on signal name via caller is not available; use queued events below.

func _play(kind: String, vol: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var stream: AudioStream = null
	if _sfx_recipes != null and _sfx_recipes.has_method("get_stream"):
		stream = _sfx_recipes.get_stream(kind)
	if stream == null:
		stream = _make(kind)
	if stream == null:
		return
	for p in _pool:
		if not p.playing:
			p.stream = stream
			p.volume_db = linear_to_db(clampf(vol, 0.0, 1.0))
			p.play()
			return

func _make(kind: String) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = SR
	s.stereo = false
	var n := int(SR * 0.5)
	var d := PackedByteArray()
	d.resize(n * 2)
	var ph := 0.0
	for i in n:
		var v := 0.0
		if kind == "slide":
			v = randf_range(-1, 1) * 0.4 * (1.0 - i / float(n))
		elif kind == "wall":
			ph += 0.3
			v = sin(ph) * 0.3
		elif kind == "jump":
			v = randf_range(-1, 1) * 0.3 * (1.0 - i / float(n))
		elif kind == "land":
			v = sin(i * 0.05) * 0.6 * (1.0 - i / float(n))
		elif kind == "mantle":
			v = randf_range(-1, 1) * 0.25
		elif kind == "vault":
			v = randf_range(-1, 1) * 0.35 * (1.0 - i / float(n))
		d[i * 2] = int(clampf(v, -1, 1) * 32767) & 0xFF
		d[i * 2 + 1] = (int(clampf(v, -1, 1) * 32767) >> 8) & 0xFF
	s.data = d
	return s

func set_volume_db(v: float) -> void:
	for p in _pool:
		p.volume_db = v
