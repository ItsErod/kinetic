extends Node3D
## Range challenge: a 45 second timed run where pop-up targets appear at random "target_spawn"
## markers. +100 per kill, +25 bonus for fast kills, -50 for each target that drops unshot.
## Best score and best (fastest) kill time are saved to user://range_challenge.cfg.

signal challenge_started
signal challenge_finished(score: int)

const SAVE_PATH := "user://range_challenge.cfg"
const RUN_TIME := 45.0
const COUNTDOWN := 3
const UP_MIN := 1.5
const UP_MAX := 2.5
const KILL_POINTS := 100
const FAST_BONUS := 25
const FAST_TIME := 0.6
const MISS_PENALTY := 50
# Pop-ups stand a little in front of the static range targets so they do not overlap.
const POP_OFFSET := Vector3(0, -0.2, -2.0)

var score: int = 0
var kills: int = 0
var misses: int = 0
var time_left: float = 0.0
var running: bool = false
var counting_down: bool = false
var best_score: int = 0
var best_time: float = 0.0  # fastest single kill in seconds, 0 means none yet

var _spawn_timer: float = 0.0
var _rng := RandomNumberGenerator.new()
var _active: Array = []
var _hud: CanvasLayer = null
var _big_label: Label = null
var _result_label: Label = null
var _run_best_time: float = 0.0


func _ready() -> void:
	add_to_group("range_challenge")
	_rng.randomize()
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
	_result_label.size = Vector2(1000, 60)
	_result_label.position = Vector2(-500, 90)
	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_label.add_theme_font_size_override("font_size", 32)
	_result_label.add_theme_color_override("font_color", Color(0.3, 0.9, 1.0))
	_result_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_result_label.add_theme_constant_override("outline_size", 6)
	_result_label.visible = false
	_hud.add_child(_result_label)


func is_active() -> bool:
	return running or counting_down


func start_challenge() -> void:
	if running or counting_down:
		return
	_clear_targets()
	score = 0
	kills = 0
	misses = 0
	time_left = RUN_TIME
	_run_best_time = 0.0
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
	challenge_started.emit()


func _process(delta: float) -> void:
	if not running:
		return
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
	var t := PopTarget.new()
	t.challenge = self
	t.marker = marker
	t.life = _rng.randf_range(UP_MIN, UP_MAX)
	add_child(t)
	t.global_position = marker.global_position + POP_OFFSET
	t.pop_up()
	_active.append(t)
	return true


func _on_target_killed(t) -> void:
	if not running:
		_drop(t)
		return
	kills += 1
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


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("challenge", "best_score", best_score)
	cfg.set_value("challenge", "best_time", best_time)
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
