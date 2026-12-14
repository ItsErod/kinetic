extends Node3D
## Range challenge.
## Default mode "time_attack": a fixed sequence of RANGE_TARGET_COUNT pop-ups on the "target_spawn" markers
## (fixed order, one at a time, the last RANGE_PAIR_COUNT pop two at a time). The clock starts at GO after the
## 3, 2, 1 countdown and stops when the last target is resolved. Penalties: +1.0 s per target that retracts
## (each stays up RANGE_TARGET_UP s), +0.4 s per block of 10 shots over 24. Final time = raw + penalties.
## Medal pars live in tuning.gd under "Range challenge". Maths use scripts/systems/range_scoring.gd when it
## exists (has_method checks), otherwise the local fallbacks below.
## The old points mode is kept behind mode = "points" (45 s, +100 per kill, -50 per drop).
## Best time, best medal and best points score are saved to user://range_challenge.cfg.
## Joins group "game_events" and emits run_started / run_finished(time_ms) for time attack runs.

signal challenge_started
signal challenge_finished(score: int)
signal run_started
signal run_finished(time_ms: int)

const Tuning = preload("res://scripts/tuning.gd")
const SCORING_PATH := "res://scripts/systems/range_scoring.gd"
const SAVE_PATH := "user://range_challenge.cfg"
const COUNTDOWN := 3
# Points mode
const RUN_TIME := 45.0
const UP_MIN := 1.5
const UP_MAX := 2.5
const KILL_POINTS := 100
const FAST_BONUS := 25
const FAST_TIME := 0.6
const MISS_PENALTY := 50
# Pop-ups stand a little in front of the static range targets so they do not overlap.
const POP_OFFSET := Vector3(0, -0.2, -2.0)
# Sideways nudge when two pop-ups would share a marker.
const PAIR_NUDGE := Vector3(1.0, 0, 0)

var mode: String = "time_attack"  # "time_attack" (default) or "points" (old mode, kept for later)

var score: int = 0
var kills: int = 0
var misses: int = 0
var time_left: float = 0.0
var running: bool = false
var counting_down: bool = false
var best_score: int = 0
var best_time: float = 0.0  # points mode: fastest single kill in seconds, 0 means none yet

# Time attack state
var elapsed: float = 0.0
var shots_fired: int = 0
var targets_total: int = Tuning.RANGE_TARGET_COUNT
var targets_spawned: int = 0
var best_time_ms: int = 0  # 0 means no best yet
var best_medal: String = "none"
var last_final_ms: int = 0
var last_raw_ms: int = 0
var last_medal: String = "none"
var last_delta: String = ""
var last_best_ms: int = 0  # best before the last run, used for the delta
var last_new_best: bool = false
var has_result: bool = false
var result_line: String = ""

var _spawn_timer: float = 0.0
var _rng := RandomNumberGenerator.new()
var _active: Array = []
var _hud: CanvasLayer = null
var _big_label: Label = null
var _result_label: Label = null
var _run_best_time: float = 0.0
var _sequence: Array = []
var _scoring = null
var _gun: Node = null


func _ready() -> void:
	add_to_group("range_challenge")
	add_to_group("game_events")
	_rng.randomize()
	if ResourceLoader.exists(SCORING_PATH):
		var scr = load(SCORING_PATH)
		if scr is GDScript and scr.can_instantiate():
			_scoring = scr.new()
	_load()
	_build_hud()


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 20
	add_child(_hud)

	_big_label = Label.new()
	_big_label.set_anchors_preset(Control.PRESET_CENTER)
	_big_label.size = Vector2(400, 160)
	_big_label.position = Vector2(-200, -140)
	_big_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_big_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_big_label.add_theme_font_size_override("font_size", 120)
	_big_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	_big_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_big_label.add_theme_constant_override("outline_size", 10)
	_big_label.visible = false
	_hud.add_child(_big_label)

	_result_label = Label.new()
	_result_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_result_label.size = Vector2(1200, 60)
	_result_label.position = Vector2(-600, 90)
	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_label.add_theme_font_size_override("font_size", 32)
	_result_label.add_theme_color_override("font_color", Color(0.3, 0.9, 1.0))
	_result_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_result_label.add_theme_constant_override("outline_size", 6)
	_result_label.visible = false
	_hud.add_child(_result_label)


func is_active() -> bool:
	return running or counting_down


func is_time_attack() -> bool:
	return mode != "points"


func start_challenge() -> void:
	if running or counting_down:
		return
	_clear_targets()
	score = 0
	kills = 0
	misses = 0
	time_left = RUN_TIME
	_run_best_time = 0.0
	elapsed = 0.0
	shots_fired = 0
	targets_spawned = 0
	targets_total = Tuning.RANGE_TARGET_COUNT
	counting_down = true
	if _result_label != null:
		_result_label.visible = false
	_countdown_step(COUNTDOWN)


func _countdown_step(n: int) -> void:
	if not is_inside_tree():
		return
	if n <= 0:
		if _big_label != null:
			_big_label.text = "GO"
			get_tree().create_timer(0.5).timeout.connect(_hide_big)
		_begin_run()
		return
	if _big_label != null:
		_big_label.text = str(n)
		_big_label.visible = true
	get_tree().create_timer(1.0).timeout.connect(_countdown_step.bind(n - 1))


func _hide_big() -> void:
	if _big_label != null and _big_label.text == "GO":
		_big_label.visible = false


func _begin_run() -> void:
	counting_down = false
	running = true
	_spawn_timer = 0.2
	if is_time_attack():
		_build_sequence()
		if _sequence.is_empty():
			push_warning("range_challenge: no target_spawn markers, time attack cancelled")
			running = false
			return
		_connect_gun()
		elapsed = 0.0
		run_started.emit()
		_spawn_next_wave()
	challenge_started.emit()


func _process(delta: float) -> void:
	if not running:
		return
	if is_time_attack():
		_process_time_attack(delta)
	else:
		_process_points(delta)


# ---------------------------------------------------------------- time attack

func _build_sequence() -> void:
	_sequence.clear()
	var markers: Array = []
	for m in get_tree().get_nodes_in_group("target_spawn"):
		if m is Node3D:
			markers.append(m)
	if markers.is_empty():
		return
	# Fixed order: sort by lane (x) then depth (z) then name so every run is identical.
	markers.sort_custom(func(a, b):
		var pa: Vector3 = a.global_position
		var pb: Vector3 = b.global_position
		if not is_equal_approx(pa.x, pb.x):
			return pa.x < pb.x
		if not is_equal_approx(pa.z, pb.z):
			return pa.z < pb.z
		return str(a.name) < str(b.name))
	# Stride through the lanes so consecutive targets switch lanes instead of stepping to a neighbour.
	var n := markers.size()
	var stride := 1
	if n > 2:
		stride = int(n / 2) + 1
		while _gcd(stride, n) != 1:
			stride += 1
	for i in targets_total:
		_sequence.append(markers[(i * stride) % n])


func _gcd(a: int, b: int) -> int:
	while b != 0:
		var t := a % b
		a = b
		b = t
	return a


func _spawn_next_wave() -> void:
	if targets_spawned >= targets_total:
		return
	var singles := targets_total - Tuning.RANGE_PAIR_COUNT
	var count := 1
	if targets_spawned >= singles:
		count = mini(2, targets_total - targets_spawned)
	var used: Array = []
	for i in count:
		var marker: Node3D = _sequence[targets_spawned]
		var offset := Vector3.ZERO
		if used.has(marker):
			offset = PAIR_NUDGE
		used.append(marker)
		_spawn_at(marker, Tuning.RANGE_TARGET_UP, offset)
		targets_spawned += 1


func _process_time_attack(delta: float) -> void:
	elapsed += delta
	for t in _active.duplicate():
		if not is_instance_valid(t):
			_active.erase(t)
			continue
		t.age += delta
		if t.alive and t.age >= t.life:
			misses += 1
			_drop(t)
	_advance_time_attack()


func _advance_time_attack() -> void:
	if not running:
		return
	var alive_count := 0
	for t in _active:
		if is_instance_valid(t) and t.alive:
			alive_count += 1
	if alive_count > 0:
		return
	if targets_spawned >= targets_total:
		_finish_time_attack()
	else:
		_spawn_next_wave()


func _connect_gun() -> void:
	_disconnect_gun()
	var g = get_tree().get_first_node_in_group("gun")
	if g != null and g.has_signal("weapon_fired"):
		_gun = g
		_gun.connect("weapon_fired", _on_weapon_fired)


func _disconnect_gun() -> void:
	if is_instance_valid(_gun) and _gun.is_connected("weapon_fired", _on_weapon_fired):
		_gun.disconnect("weapon_fired", _on_weapon_fired)
	_gun = null


func _on_weapon_fired(_shooter = null) -> void:
	if running and is_time_attack():
		shots_fired += 1


func raw_ms() -> int:
	return int(round(elapsed * 1000.0))


func penalty_ms() -> int:
	return compute_final_ms(0, misses, shots_fired)


func miss_penalty_ms() -> int:
	return misses * Tuning.RANGE_MISS_PENALTY_MS


func shot_penalty_ms() -> int:
	return penalty_ms() - miss_penalty_ms()


func current_final_ms() -> int:
	return compute_final_ms(raw_ms(), misses, shots_fired)


func compute_final_ms(raw: int, missed: int, shots: int) -> int:
	if _scoring != null and _scoring.has_method("final_time_ms"):
		return int(_scoring.final_time_ms(raw, missed, shots, Tuning.RANGE_PAR_SHOTS, Tuning.RANGE_MISS_PENALTY_MS, Tuning.RANGE_SHOT_PENALTY_MS))
	var total := raw + missed * Tuning.RANGE_MISS_PENALTY_MS
	var over := shots - Tuning.RANGE_PAR_SHOTS
	if over > 0:
		var blocks := int(ceil(float(over) / float(Tuning.RANGE_SHOT_BLOCK)))
		total += blocks * Tuning.RANGE_SHOT_PENALTY_MS
	return total


func medal_for(final_ms: int) -> String:
	if _scoring != null and _scoring.has_method("medal"):
		return str(_scoring.medal(final_ms, Tuning.RANGE_GOLD_MS, Tuning.RANGE_SILVER_MS, Tuning.RANGE_BRONZE_MS))
	if final_ms <= Tuning.RANGE_GOLD_MS:
		return "gold"
	if final_ms <= Tuning.RANGE_SILVER_MS:
		return "silver"
	if final_ms <= Tuning.RANGE_BRONZE_MS:
		return "bronze"
	return "none"


func format_ms(ms: int) -> String:
	if _scoring != null and _scoring.has_method("format_ms"):
		return str(_scoring.format_ms(ms))
	var m := maxi(ms, 0)
	return "%02d:%02d.%03d" % [m / 60000, (m % 60000) / 1000, m % 1000]


func delta_text(final_ms: int, prev_best_ms: int) -> String:
	if _scoring != null and _scoring.has_method("delta_text"):
		return str(_scoring.delta_text(final_ms, prev_best_ms))
	if prev_best_ms == 0 or final_ms < prev_best_ms:
		return "NEW BEST"
	return "+%.3f s" % ((final_ms - prev_best_ms) / 1000.0)


func _finish_time_attack() -> void:
	running = false
	_disconnect_gun()
	_clear_targets()
	last_raw_ms = raw_ms()
	last_final_ms = current_final_ms()
	last_medal = medal_for(last_final_ms)
	last_best_ms = best_time_ms
	last_delta = delta_text(last_final_ms, last_best_ms)
	# Signed delta against the previous best, shown even on a new best.
	if last_best_ms > 0 and last_final_ms < last_best_ms:
		last_delta = "NEW BEST -%.3f s" % ((last_best_ms - last_final_ms) / 1000.0)
	last_new_best = best_time_ms == 0 or last_final_ms < best_time_ms
	if last_new_best:
		best_time_ms = last_final_ms
		best_medal = last_medal
	_save()
	has_result = true
	result_line = "FINAL %s  BEST %s  %s  %s" % [format_ms(last_final_ms), format_ms(best_time_ms), last_medal.to_upper(), last_delta]
	if _result_label != null:
		_result_label.text = "RANGE  " + result_line + "   (RAW %s  +%d MISS  %d SHOTS)" % [format_ms(last_raw_ms), misses, shots_fired]
		_result_label.visible = true
		get_tree().create_timer(6.0).timeout.connect(_hide_result)
	run_finished.emit(last_final_ms)
	challenge_finished.emit(last_final_ms)


# ---------------------------------------------------------------- points mode (off by default)

func _process_points(delta: float) -> void:
	time_left -= delta
	if time_left <= 0.0:
		time_left = 0.0
		_finish()
		return

	# Expire targets that have been up too long.
	for t in _active.duplicate():
		if not is_instance_valid(t):
			_active.erase(t)
			continue
		t.age += delta
		if t.alive and t.age >= t.life:
			misses += 1
			score -= MISS_PENALTY
			_drop(t)

	# Keep one or two targets up.
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = _rng.randf_range(0.3, 0.8)
		var alive_count := 0
		for t in _active:
			if is_instance_valid(t) and t.alive:
				alive_count += 1
		var want: int = _rng.randi_range(1, 2)
		while alive_count < want:
			if not _spawn_popup():
				break
			alive_count += 1


func _spawn_popup() -> bool:
	var markers: Array = []
	for m in get_tree().get_nodes_in_group("target_spawn"):
		if not (m is Node3D):
			continue
		var taken := false
		for t in _active:
			if is_instance_valid(t) and t.alive and t.marker == m:
				taken = true
				break
		if not taken:
			markers.append(m)
	if markers.is_empty():
		return false
	var marker: Node3D = markers[_rng.randi_range(0, markers.size() - 1)]
	_spawn_at(marker, _rng.randf_range(UP_MIN, UP_MAX), Vector3.ZERO)
	return true


func _spawn_at(marker: Node3D, life: float, offset: Vector3) -> void:
	var t := PopTarget.new()
	t.challenge = self
	t.marker = marker
	t.life = life
	add_child(t)
	t.global_position = marker.global_position + POP_OFFSET + offset
	t.pop_up()
	_active.append(t)


func _on_target_killed(t) -> void:
	if not running:
		_drop(t)
		return
	kills += 1
	if is_time_attack():
		_drop(t)
		_advance_time_attack()
		return
	score += KILL_POINTS
	var react: float = t.age
	if react < FAST_TIME:
		score += FAST_BONUS
	if _run_best_time <= 0.0 or react < _run_best_time:
		_run_best_time = react
	_drop(t)


func _drop(t) -> void:
	t.alive = false
	_active.erase(t)
	if is_instance_valid(t):
		t.drop_down()


func _clear_targets() -> void:
	for t in _active:
		if is_instance_valid(t):
			t.queue_free()
	_active.clear()


func _finish() -> void:
	running = false
	_clear_targets()
	var new_best := score > best_score
	if new_best:
		best_score = score
	if _run_best_time > 0.0 and (best_time <= 0.0 or _run_best_time < best_time):
		best_time = _run_best_time
	_save()
	if _result_label != null:
		var line := "RANGE CHALLENGE  SCORE %d   KILLS %d   MISSES %d   BEST %d" % [score, kills, misses, best_score]
		if new_best:
			line += "   NEW BEST"
		_result_label.text = line
		_result_label.visible = true
		get_tree().create_timer(6.0).timeout.connect(_hide_result)
	challenge_finished.emit(score)


func _hide_result() -> void:
	if _result_label != null and not running:
		_result_label.visible = false


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	best_score = int(cfg.get_value("challenge", "best_score", 0))
	best_time = float(cfg.get_value("challenge", "best_time", 0.0))
	best_time_ms = int(cfg.get_value("time_attack", "best_time_ms", 0))
	best_medal = str(cfg.get_value("time_attack", "best_medal", "none"))


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("challenge", "best_score", best_score)
	cfg.set_value("challenge", "best_time", best_time)
	cfg.set_value("time_attack", "best_time_ms", best_time_ms)
	cfg.set_value("time_attack", "best_medal", best_medal)
	cfg.save(SAVE_PATH)


class PopTarget extends StaticBody3D:
	var challenge = null
	var marker: Node3D = null
	var life: float = 2.0
	var age: float = 0.0
	var alive: bool = true
	var health: float = 1.0
	var pivot: Node3D
	var material: StandardMaterial3D
	var collision: CollisionShape3D

	func _init() -> void:
		# Pivot at the base so the plate flips up like a classic range pop-up.
		pivot = Node3D.new()
		add_child(pivot)
		material = StandardMaterial3D.new()
		material.albedo_color = Color(1.0, 0.15, 0.2)
		material.emission_enabled = true
		material.emission = Color(1.0, 0.15, 0.2)
		material.emission_energy_multiplier = 3.0
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var box := BoxMesh.new()
		box.size = Vector3(0.7, 1.2, 0.08)
		box.material = material
		var mi := MeshInstance3D.new()
		mi.mesh = box
		mi.position = Vector3(0, 0.6, 0)
		pivot.add_child(mi)
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.7, 1.2, 0.08)
		collision = CollisionShape3D.new()
		collision.shape = shape
		collision.position = Vector3(0, 0.6, 0)
		pivot.add_child(collision)
		collision_layer = 1
		pivot.rotation_degrees = Vector3(-90, 0, 0)

	func _ready() -> void:
		add_to_group("target")

	func pop_up() -> void:
		var tw := create_tween()
		tw.set_trans(Tween.TRANS_BACK)
		tw.set_ease(Tween.EASE_OUT)
		tw.tween_property(pivot, "rotation_degrees", Vector3.ZERO, 0.15)

	func drop_down() -> void:
		alive = false
		collision_layer = 0
		if not is_inside_tree():
			queue_free()
			return
		var tw := create_tween()
		tw.set_trans(Tween.TRANS_QUAD)
		tw.set_ease(Tween.EASE_IN)
		tw.tween_property(pivot, "rotation_degrees", Vector3(-90, 0, 0), 0.2)
		tw.tween_callback(queue_free)

	func hit(damage: float, point: Vector3) -> void:
		if not alive:
			return
		health -= damage
		material.emission = Color(1, 1, 1)
		if health <= 0.0:
			alive = false
			if challenge != null:
				challenge._on_target_killed(self)
			else:
				drop_down()
