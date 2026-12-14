extends Node3D
## Parkour practice course, built in code. Wiring: PARTS entry "res://scripts/hub/parkour_course.gd" after hub_dressing.gd.
## Layout (local space, the run goes along +Z, east is +X): start pad, two wall run corridors, three vault boxes,
## mantle ledges (1.8 m then 2.6 m), slope into a slide tunnel, takeoff deck, 4 m gap, landing pad with the finish.
## Placement: a Marker3D in group "parkour_area" wins; otherwise Tuning.COURSE_ORIGIN when the hub's "target_spawn"
## markers exist and none of them sits inside the footprint; otherwise Tuning.COURSE_FALLBACK_ORIGIN.
## Joins group "game_events" and emits run_started and run_finished(time_ms).

signal run_started
signal run_finished(time_ms: int)
signal checkpoint_reached(index: int, time_ms: int)

const Tuning = preload("res://scripts/tuning.gd")
const TRIGGER_PATH := "res://scripts/world/trigger_volume.gd"
const TRACKER_PATH := "res://scripts/systems/checkpoint_tracker.gd"

const CONCRETE := Color(0.32, 0.32, 0.34)
const CONCRETE_DARK := Color(0.2, 0.2, 0.22)
const EAST_COLOR := Color(0.1, 0.35, 1.0)
const WEST_COLOR := Color(1.0, 0.1, 0.08)
const MID_COLOR := Color(0.95, 0.95, 1.0)
const ARROW_COLOR := Color(0.1, 0.9, 1.0)
const FINISH_COLOR := Color(0.2, 1.0, 0.4)
const FALL_COLOR := Color(1.0, 0.45, 0.05)

var _mats: Dictionary = {}
var _tracker: Node = null
var _checkpoints: Array[Node3D] = []
var _next_checkpoint: int = 0
var _running: bool = false
var _start_ms: int = 0
var _last_ms: int = -1
var _best_ms: int = -1
var _label: Label3D = null
var _start_marker: Marker3D = null


func _ready() -> void:
	add_to_group("game_events")
	add_to_group("parkour_course")
	_load_best()
	_place()
	_build_start()
	_build_wallrun()
	_build_vaults()
	_build_mantle()
	_build_slide()
	_build_gap()
	_build_arrows()
	_build_checkpoints()
	_build_label()


# Placement ------------------------------------------------------------------------------------------------

func _place() -> void:
	var area := get_tree().get_first_node_in_group("parkour_area")
	if area is Node3D and area.is_inside_tree():
		global_transform = (area as Node3D).global_transform
		return
	var markers := get_tree().get_nodes_in_group("target_spawn")
	if markers.is_empty():
		position = Tuning.COURSE_FALLBACK_ORIGIN
		return
	var o: Vector3 = Tuning.COURSE_ORIGIN
	var length := _course_length()
	var rect := Rect2(o.x - Tuning.COURSE_HALF_WIDTH, o.z, Tuning.COURSE_HALF_WIDTH * 2.0, length)
	for m in markers:
		if m is Node3D and (m as Node3D).is_inside_tree():
			var p: Vector3 = (m as Node3D).global_position
			if rect.has_point(Vector2(p.x, p.z)):
				position = Tuning.COURSE_FALLBACK_ORIGIN
				return
	position = o


func _course_length() -> float:
	return _landing_z() + Tuning.COURSE_LANDING


# Section z positions ---------------------------------------------------------------------------------------

func _mantle_end_z() -> float:
	return Tuning.COURSE_MANTLE_Z + Tuning.COURSE_MANTLE_DEPTH + Tuning.COURSE_MANTLE_HIGH_DEPTH


func _tunnel_z() -> float:
	return _mantle_end_z() + Tuning.COURSE_SLOPE_LEN


func _deck_z() -> float:
	return _tunnel_z() + Tuning.COURSE_TUNNEL_LEN + Tuning.COURSE_TAKEOFF_RAMP


func _landing_z() -> float:
	return _deck_z() + Tuning.COURSE_TAKEOFF_DECK + Tuning.COURSE_GAP


# Geometry helpers ------------------------------------------------------------------------------------------

func _mat(color: Color, glow: float) -> StandardMaterial3D:
	var key := "%s_%s" % [color.to_html(), glow]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9 if glow <= 0.0 else 0.5
	m.metallic = 0.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	_mats[key] = m
	return m


func _visual(size: Vector3, pos: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent != null else self).add_child(mi)
	return mi


func _solid(size: Vector3, pos: Vector3, color: Color = CONCRETE, group: String = "") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = _mat(color, 0.0)
	mi.mesh = bm
	body.add_child(mi)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	if group != "":
		body.add_to_group(group)
	add_child(body)
	return body


## Top edge strips along both long edges of a box (local to the body).
func _edge_strips(body: Node3D, size: Vector3, color: Color) -> void:
	var s: float = Tuning.COURSE_EDGE_STRIP
	var m := _mat(color, Tuning.COURSE_EDGE_GLOW)
	var top := size.y * 0.5
	if size.z >= size.x:
		for side in [-1.0, 1.0]:
			_visual(Vector3(s, s, size.z), Vector3(side * (size.x * 0.5 + s * 0.25), top - s * 0.5, 0.0), m, body)
	else:
		for side in [-1.0, 1.0]:
			_visual(Vector3(size.x, s, s), Vector3(0.0, top - s * 0.5, side * (size.z * 0.5 + s * 0.25)), m, body)


# Sections --------------------------------------------------------------------------------------------------

func _build_start() -> void:
	var pad: float = Tuning.COURSE_START_PAD
	var h: float = Tuning.COURSE_START_PAD_H
	var body := _solid(Vector3(pad, h, pad), Vector3(0.0, h * 0.5, pad * 0.5), CONCRETE_DARK)
	_edge_strips(body, Vector3(pad, h, pad), MID_COLOR)
	_visual(Vector3(pad, 0.02, 0.25), Vector3(0.0, h + 0.01, pad - 0.2), _mat(FINISH_COLOR, Tuning.COURSE_ARROW_GLOW))
	_start_marker = Marker3D.new()
	_start_marker.name = "course_start"
	_start_marker.position = Vector3(0.0, h + 0.05, 1.5)
	_start_marker.rotation_degrees = Vector3(0.0, 180.0, 0.0)  # face +Z (Godot forward is -Z)
	_start_marker.add_to_group("course_start")
	add_child(_start_marker)


func _build_wallrun() -> void:
	var z0: float = Tuning.COURSE_WALLRUN_Z
	var length: float = Tuning.COURSE_WALLRUN_LEN
	var h: float = Tuning.COURSE_WALLRUN_H
	var t: float = Tuning.COURSE_WALLRUN_THICK
	var gap: float = Tuning.COURSE_WALLRUN_HALF_GAP
	var walls := [[-gap, WEST_COLOR], [0.0, MID_COLOR], [gap, EAST_COLOR]]
	for w in walls:
		var x: float = w[0]
		var size := Vector3(t, h, length)
		var body := _solid(size, Vector3(x, h * 0.5, z0 + length * 0.5), CONCRETE, "wallrun")
		var c: Color = w[1]
		var m := _mat(c, Tuning.COURSE_EDGE_GLOW)
		var s: float = Tuning.COURSE_EDGE_STRIP
		# Strips on every running face: top, a waist line at run height and the bottom, on both faces.
		for side in [-1.0, 1.0]:
			var fx: float = side * (t * 0.5 + s * 0.25)
			for y in [h * 0.5 - s * 0.5, -h * 0.5 + 1.4, -h * 0.5 + s * 0.5]:
				_visual(Vector3(s, s, length), Vector3(fx, y, 0.0), m, body)
			# Vertical end strips so the wall entry reads from the start pad.
			for ez in [-length * 0.5 + s * 0.5, length * 0.5 - s * 0.5]:
				_visual(Vector3(s, h, s), Vector3(fx, 0.0, ez), m, body)


func _build_vaults() -> void:
	var h: float = Tuning.COURSE_VAULT_H
	var d: float = Tuning.COURSE_VAULT_DEPTH
	var w: float = Tuning.COURSE_VAULT_WIDTH
	for i in Tuning.COURSE_VAULT_COUNT:
		var z: float = Tuning.COURSE_VAULT_Z + i * Tuning.COURSE_VAULT_SPACING
		var size := Vector3(w, h, d)
		var body := _solid(size, Vector3(0.0, h * 0.5, z), CONCRETE, "vault")
		_edge_strips(body, size, MID_COLOR)


func _build_mantle() -> void:
	var w: float = Tuning.COURSE_MANTLE_WIDTH
	var z: float = Tuning.COURSE_MANTLE_Z
	var low: float = Tuning.COURSE_MANTLE_LOW_H
	var high: float = Tuning.COURSE_MANTLE_HIGH_H
	var d1: float = Tuning.COURSE_MANTLE_DEPTH
	var d2: float = Tuning.COURSE_MANTLE_HIGH_DEPTH
	var s1 := Vector3(w, low, d1)
	var b1 := _solid(s1, Vector3(0.0, low * 0.5, z + d1 * 0.5), CONCRETE, "mantle")
	_edge_strips(b1, s1, MID_COLOR)
	var s2 := Vector3(w, high, d2)
	var b2 := _solid(s2, Vector3(0.0, high * 0.5, z + d1 + d2 * 0.5), CONCRETE, "mantle")
	_edge_strips(b2, s2, MID_COLOR)


func _build_slide() -> void:
	var w: float = Tuning.COURSE_TUNNEL_WIDTH
	var high: float = Tuning.COURSE_MANTLE_HIGH_H
	var slope_len: float = Tuning.COURSE_SLOPE_LEN
	var z0 := _mantle_end_z()
	# Slope from the top of the high ledge down to the floor at the tunnel mouth.
	var run := Vector2(slope_len, high)
	var slope_len_real := run.length()
	var slope := _solid(Vector3(w, 0.3, slope_len_real), Vector3(0.0, high * 0.5 - 0.15, z0 + slope_len * 0.5), CONCRETE, "slide_slope")
	slope.rotation.x = atan2(high, slope_len)
	_edge_strips(slope, Vector3(w, 0.3, slope_len_real), MID_COLOR)
	# Tunnel: low ceiling and two side walls.
	var tz := _tunnel_z()
	var tl: float = Tuning.COURSE_TUNNEL_LEN
	var ceil_h: float = Tuning.COURSE_TUNNEL_CEIL
	var roof_t := 0.4
	var roof := _solid(Vector3(w + 1.0, roof_t, tl), Vector3(0.0, ceil_h + roof_t * 0.5, tz + tl * 0.5), CONCRETE_DARK, "slide_tunnel")
	# Warning strip on the roof lip facing the runner.
	_visual(Vector3(w + 1.0, Tuning.COURSE_EDGE_STRIP * 2.0, Tuning.COURSE_EDGE_STRIP), Vector3(0.0, -roof_t * 0.5, -tl * 0.5 - 0.03), _mat(FALL_COLOR, Tuning.COURSE_EDGE_GLOW), roof)
	for side in [-1.0, 1.0]:
		var wall_size := Vector3(0.5, ceil_h, tl)
		_solid(wall_size, Vector3(side * (w * 0.5 + 0.25), ceil_h * 0.5, tz + tl * 0.5), CONCRETE, "slide_tunnel")
	# Ramp up to the takeoff deck, then the deck.
	var deck_h: float = Tuning.COURSE_DECK_H
	var rl: float = Tuning.COURSE_TAKEOFF_RAMP
	var rz := tz + tl
	var ramp_len := Vector2(rl, deck_h).length()
	var ramp := _solid(Vector3(w, 0.3, ramp_len), Vector3(0.0, deck_h * 0.5 - 0.15, rz + rl * 0.5), CONCRETE)
	ramp.rotation.x = -atan2(deck_h, rl)
	_edge_strips(ramp, Vector3(w, 0.3, ramp_len), MID_COLOR)


func _build_gap() -> void:
	var deck_h: float = Tuning.COURSE_DECK_H
	var w: float = Tuning.COURSE_TUNNEL_WIDTH + 1.0
	var dz := _deck_z()
	var dd: float = Tuning.COURSE_TAKEOFF_DECK
	var deck_size := Vector3(w, deck_h, dd)
	var deck := _solid(deck_size, Vector3(0.0, deck_h * 0.5, dz + dd * 0.5), CONCRETE)
	_edge_strips(deck, deck_size, MID_COLOR)
	# Takeoff line.
	_visual(Vector3(w, 0.02, 0.2), Vector3(0.0, deck_h * 0.5 + 0.01, dd * 0.5 - 0.1), _mat(FALL_COLOR, Tuning.COURSE_EDGE_GLOW), deck)
	# Gap floor glows orange; touching it cancels the run.
	var gz := dz + dd
	var gap: float = Tuning.COURSE_GAP
	_visual(Vector3(w, 0.02, gap), Vector3(0.0, 0.01, gz + gap * 0.5), _mat(FALL_COLOR, 1.5))
	var fall := _make_trigger(Vector3(w + 2.0, 0.6, gap), Vector3(0.0, 0.3, gz + gap * 0.5), "CourseFall")
	_connect_trigger(fall, _on_fall)
	# Landing pad.
	var lz := _landing_z()
	var ll: float = Tuning.COURSE_LANDING
	var pad_size := Vector3(ll, deck_h, ll)
	var pad := _solid(pad_size, Vector3(0.0, deck_h * 0.5, lz + ll * 0.5), CONCRETE_DARK)
	_edge_strips(pad, pad_size, FINISH_COLOR)
	_visual(Vector3(ll - 1.0, 0.02, ll - 1.0), Vector3(0.0, deck_h * 0.5 + 0.01, 0.0), _mat(FINISH_COLOR, 0.8), pad)


func _build_arrows() -> void:
	var m := _mat(ARROW_COLOR, Tuning.COURSE_ARROW_GLOW)
	var spots := [
		Vector3(0.0, Tuning.COURSE_START_PAD_H, 4.0),
		Vector3(-2.75, 0.0, Tuning.COURSE_WALLRUN_Z + 2.0),
		Vector3(2.75, 0.0, Tuning.COURSE_WALLRUN_Z + 2.0),
		Vector3(0.0, 0.0, Tuning.COURSE_VAULT_Z - 2.0),
		Vector3(0.0, 0.0, Tuning.COURSE_VAULT_Z + 2.5),
		Vector3(0.0, 0.0, Tuning.COURSE_VAULT_Z + 7.5),
		Vector3(0.0, 0.0, Tuning.COURSE_MANTLE_Z - 1.5),
		Vector3(0.0, 0.0, _tunnel_z() + 2.0),
		Vector3(0.0, 0.0, _tunnel_z() + 5.0),
	]
	for p in spots:
		_arrow(p + Vector3(0.0, 0.015, 0.0), m)


## Flat chevron pointing +Z.
func _arrow(pos: Vector3, m: Material) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	for side in [-1.0, 1.0]:
		var bar := _visual(Vector3(0.18, 0.02, 1.0), Vector3(side * 0.3, 0.0, 0.0), m, root)
		bar.rotation.y = side * deg_to_rad(40.0)


# Triggers and timing --------------------------------------------------------------------------------------

func _make_trigger(size: Vector3, pos: Vector3, trigger_name: String) -> Area3D:
	var area: Area3D = null
	if ResourceLoader.exists(TRIGGER_PATH):
		var script = load(TRIGGER_PATH)
		if script != null:
			area = script.new()
			area.set("size", size)
			area.set("filter_group", "player")
	if area == null:
		area = Area3D.new()
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		area.add_child(col)
	area.name = trigger_name
	area.position = pos
	area.monitoring = true
	add_child(area)
	return area


func _connect_trigger(area: Area3D, handler: Callable) -> void:
	if area.has_signal("entered"):
		area.connect("entered", _on_volume_entered.bind(area, handler))
	else:
		area.body_entered.connect(_on_area_body_entered.bind(handler))


func _on_volume_entered(body: Node3D, area: Area3D, handler: Callable) -> void:
	handler.call(body)
	if area.has_method("reset"):
		area.call_deferred("reset")


func _on_area_body_entered(body: Node3D, handler: Callable) -> void:
	if body.is_in_group("player"):
		handler.call(body)


func _build_checkpoints() -> void:
	if ResourceLoader.exists(TRACKER_PATH):
		var script = load(TRACKER_PATH)
		if script != null:
			_tracker = script.new()
			_tracker.name = "CheckpointTracker"
			add_child(_tracker)
	var pad: float = Tuning.COURSE_START_PAD
	var start := _make_trigger(Vector3(pad, 3.0, 0.6), Vector3(0.0, 1.5, pad + 0.3), "CourseStart")
	_connect_trigger(start, _on_start)
	var span: float = Tuning.COURSE_HALF_WIDTH * 2.0
	var deck_h: float = Tuning.COURSE_DECK_H
	var cps := [
		Vector3(0.0, 2.0, Tuning.COURSE_WALLRUN_Z + Tuning.COURSE_WALLRUN_LEN + 0.5),
		Vector3(0.0, 2.0, Tuning.COURSE_VAULT_Z + (Tuning.COURSE_VAULT_COUNT - 1) * Tuning.COURSE_VAULT_SPACING + 1.5),
		Vector3(0.0, Tuning.COURSE_MANTLE_HIGH_H + 1.0, _mantle_end_z() - 0.8),
		Vector3(0.0, 1.0, _tunnel_z() + Tuning.COURSE_TUNNEL_LEN * 0.5),
	]
	for i in cps.size():
		var cp := _make_trigger(Vector3(span, 2.0, 1.0), cps[i], "CourseCheckpoint%d" % i)
		cp.set_meta("order", i)
		cp.add_to_group("parkour_checkpoint")
		_checkpoints.append(cp)
		if _tracker != null:
			if _tracker.has_method("register_checkpoint"):
				_tracker.call("register_checkpoint", cp)
			elif _tracker.has_method("register_gate"):
				_tracker.call("register_gate", cp)
			_connect_trigger(cp, _on_checkpoint.bind(i))
	var ll: float = Tuning.COURSE_LANDING
	var finish := _make_trigger(Vector3(ll, 2.5, ll), Vector3(0.0, deck_h + 1.25, _landing_z() + ll * 0.5), "CourseFinish")
	_connect_trigger(finish, _on_finish)


func _on_start(_body: Node3D) -> void:
	_running = true
	_next_checkpoint = 0
	_start_ms = Time.get_ticks_msec()
	if _tracker != null and _tracker.has_method("reset"):
		_tracker.call("reset")
	run_started.emit()
	_update_label("GO")


func _on_checkpoint(_body: Node3D, index: int) -> void:
	if not _running or index != _next_checkpoint:
		return
	_next_checkpoint += 1
	checkpoint_reached.emit(index, Time.get_ticks_msec() - _start_ms)


func _on_fall(_body: Node3D) -> void:
	if not _running:
		return
	_running = false
	_update_label("MISSED THE GAP")


func _on_finish(_body: Node3D) -> void:
	if not _running:
		return
	_running = false
	if _next_checkpoint < _checkpoints.size():
		_update_label("SKIPPED %d CHECKPOINTS" % (_checkpoints.size() - _next_checkpoint))
		return
	var t := Time.get_ticks_msec() - _start_ms
	_last_ms = t
	if _best_ms < 0 or t < _best_ms:
		_best_ms = t
	_save_times()
	run_finished.emit(t)
	_update_label("")


# Readout ---------------------------------------------------------------------------------------------------

func _build_label() -> void:
	_label = Label3D.new()
	_label.name = "CourseTimes"
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 96
	_label.pixel_size = 0.01
	_label.outline_size = 12
	_label.modulate = FINISH_COLOR
	_label.no_depth_test = false
	_label.position = Vector3(0.0, Tuning.COURSE_DECK_H + Tuning.COURSE_LABEL_H, _landing_z() + Tuning.COURSE_LANDING * 0.5)
	add_child(_label)
	_update_label("")


func _update_label(status: String) -> void:
	if _label == null:
		return
	var text := "PARKOUR COURSE\nLAST %s\nBEST %s" % [_fmt(_last_ms), _fmt(_best_ms)]
	if status != "":
		text = status + "\n" + text
	_label.text = text


static func _fmt(ms: int) -> String:
	if ms < 0:
		return "--.--"
	return "%d.%02d" % [floori(ms / 1000.0), floori((ms % 1000) / 10.0)]


func _load_best() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(Tuning.COURSE_SAVE_PATH) == OK:
		_best_ms = int(cfg.get_value("course", "best_ms", -1))
		_last_ms = int(cfg.get_value("course", "last_ms", -1))


func _save_times() -> void:
	var cfg := ConfigFile.new()
	cfg.load(Tuning.COURSE_SAVE_PATH)
	cfg.set_value("course", "best_ms", _best_ms)
	cfg.set_value("course", "last_ms", _last_ms)
	cfg.save(Tuning.COURSE_SAVE_PATH)


func get_start_marker() -> Marker3D:
	return _start_marker


func is_running() -> bool:
	return _running
