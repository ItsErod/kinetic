extends Node
## KINETIC animation level of detail for bot crowds (D34). Joins group "anim_lod". Keeps a ten bot match inside the
## frame budget by updating far and unseen soldiers less often:
##   near (inside LOD_NEAR)       every frame, procedural layers on (parkour and ledge IK, aim)
##   mid (LOD_NEAR to LOD_FAR)    every LOD_MID_DIVISOR frames, procedural layers off
##   far (beyond LOD_FAR)         every LOD_FAR_DIVISOR frames, plain clip pose (layers off)
##   hidden (outside the view)    LOD_HIDDEN_HZ updates a second, layers off
## Distances and the view test use the group "player_camera" camera (else the viewport camera). Updates are spread
## over frames by registration order so a crowd does not all update on the same frame.
## API: register(soldier), unregister(soldier), set_budget_ms(ms), get_stats() -> Dictionary, level_of(soldier),
## step(delta) (called from _process; tests call it). A soldier's AnimationTree (soldier_factory controller_of) is put
## in manual mode while registered and advanced here; unregister puts it back. Over budget, the distances shrink by
## LOD_SCALE_STEP (down to LOD_SCALE_MIN) and grow back when the cost drops under 70 percent of the budget.
## Wiring: PARTS entry "res://scripts/game/anim_lod.gd"; whoever spawns bots calls register on it (group anim_lod).

const DuetAnimTuning = preload("res://scripts/game/duet_anim_tuning.gd")
const SoldierFactory = preload("res://scripts/game/soldier_factory.gd")

const NEAR := "near"
const MID := "mid"
const FAR := "far"
const HIDDEN := "hidden"

var budget_ms := DuetAnimTuning.LOD_BUDGET_MS
var lod_scale := 1.0
## Camera override for tests; null means the player camera.
var camera: Camera3D = null

var _entries: Array[Dictionary] = []   # {soldier, tree, mode, slot, acc, level, updates, cost_us}
var _frame := 0
var _frame_costs: Array[float] = []    # ms per frame, last LOD_COST_WINDOW frames
var _update_costs: Array[float] = []   # ms per soldier update, last few hundred
var _next_slot := 0


func _init() -> void:
	name = "AnimLOD"
	add_to_group("anim_lod")


func _process(delta: float) -> void:
	step(delta)


func register(soldier: Node3D) -> void:
	if soldier == null or _find(soldier) >= 0:
		return
	var tree: AnimationTree = SoldierFactory.controller_of(soldier)
	var e := {"soldier": soldier, "tree": tree, "mode": -1, "slot": _next_slot, "acc": 0.0, "level": NEAR,
			"updates": 0}
	_next_slot += 1
	if tree != null:
		e["mode"] = tree.callback_mode_process
		tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_entries.append(e)
	_set_layers(soldier, true)


func unregister(soldier: Node3D) -> void:
	var i := _find(soldier)
	if i < 0:
		return
	var e := _entries[i]
	_entries.remove_at(i)
	_restore(e)


func is_registered(soldier: Node3D) -> bool:
	return _find(soldier) >= 0


func count() -> int:
	return _entries.size()


func set_budget_ms(ms: float) -> void:
	budget_ms = maxf(ms, 0.0)


func level_of(soldier: Node3D) -> String:
	var i := _find(soldier)
	return str(_entries[i]["level"]) if i >= 0 else ""


func updates_of(soldier: Node3D) -> int:
	var i := _find(soldier)
	return int(_entries[i]["updates"]) if i >= 0 else 0


func near_distance() -> float:
	return DuetAnimTuning.LOD_NEAR * lod_scale


func far_distance() -> float:
	return DuetAnimTuning.LOD_FAR * lod_scale


func get_stats() -> Dictionary:
	var levels := {NEAR: 0, MID: 0, FAR: 0, HIDDEN: 0}
	for e in _entries:
		levels[e["level"]] = int(levels[e["level"]]) + 1
	return {
		"count": _entries.size(),
		"avg_update_ms": _avg(_update_costs),
		"frame_ms": _avg(_frame_costs),
		"budget_ms": budget_ms,
		"lod_scale": lod_scale,
		"near_m": near_distance(),
		"far_m": far_distance(),
		"levels": levels,
	}


static func _avg(a: Array[float]) -> float:
	if a.is_empty():
		return 0.0
	var s := 0.0
	for v in a:
		s += v
	return s / float(a.size())


func _cam() -> Camera3D:
	if camera != null and is_instance_valid(camera):
		return camera
	if not is_inside_tree():
		return null
	var c := get_tree().get_first_node_in_group("player_camera") as Camera3D
	if c == null and get_viewport() != null:
		c = get_viewport().get_camera_3d()
	return c


## The level for a soldier at pos seen from cam (no camera counts as near and visible).
func pick_level(pos: Vector3, cam: Camera3D) -> String:
	if cam == null or not cam.is_inside_tree():
		return NEAR
	if not cam.is_position_in_frustum(pos + Vector3(0, 1.0, 0)) and not cam.is_position_in_frustum(pos):
		return HIDDEN
	var d := cam.global_position.distance_to(pos)
	if d <= near_distance():
		return NEAR
	if d <= far_distance():
		return MID
	return FAR


func step(delta: float) -> void:
	_frame += 1
	var cam := _cam()
	var frame_us := 0
	for e in _entries.duplicate():
		var s: Variant = e["soldier"]
		if not is_instance_valid(s) or not (s as Node3D).is_inside_tree():
			if not is_instance_valid(s):
				_entries.erase(e)
			continue
		var soldier := s as Node3D
		var level := pick_level(soldier.global_position, cam)
		if level != str(e["level"]):
			_set_layers(soldier, level == NEAR)
			e["level"] = level
		e["acc"] = float(e["acc"]) + delta
		var due := false
		match level:
			NEAR:
				due = true
			MID:
				due = (_frame + int(e["slot"])) % DuetAnimTuning.LOD_MID_DIVISOR == 0
			FAR:
				due = (_frame + int(e["slot"])) % DuetAnimTuning.LOD_FAR_DIVISOR == 0
			HIDDEN:
				due = float(e["acc"]) >= 1.0 / DuetAnimTuning.LOD_HIDDEN_HZ
		if not due:
			continue
		var tree: AnimationTree = e["tree"]
		var t0 := Time.get_ticks_usec()
		if tree != null and is_instance_valid(tree):
			tree.advance(float(e["acc"]))
		var cost := Time.get_ticks_usec() - t0
		frame_us += cost
		_push(_update_costs, float(cost) / 1000.0, 300)
		e["acc"] = 0.0
		e["updates"] = int(e["updates"]) + 1
	_push(_frame_costs, float(frame_us) / 1000.0, DuetAnimTuning.LOD_COST_WINDOW)
	_adjust_scale()


static func _push(a: Array[float], v: float, keep: int) -> void:
	a.append(v)
	while a.size() > keep:
		a.pop_front()


## Shrinks the LOD distances when the averaged frame cost is over budget, grows them back under 70 percent of it.
func _adjust_scale() -> void:
	if _frame_costs.size() < mini(DuetAnimTuning.LOD_COST_WINDOW, 10) or _frame % 10 != 0:
		return
	var avg := _avg(_frame_costs)
	if avg > budget_ms:
		lod_scale = maxf(lod_scale * DuetAnimTuning.LOD_SCALE_STEP, DuetAnimTuning.LOD_SCALE_MIN)
	elif avg < budget_ms * 0.7:
		lod_scale = minf(lod_scale / DuetAnimTuning.LOD_SCALE_STEP, 1.0)


## Procedural layers (SkeletonModifier3D children of the skeleton: anim_parkour, anim_ledge, anim_aim) on or off.
static func _set_layers(soldier: Node3D, on: bool) -> void:
	var sk := soldier.get_node_or_null("Skeleton3D") as Skeleton3D
	if sk == null:
		return
	for c in sk.get_children():
		if c is SkeletonModifier3D:
			(c as SkeletonModifier3D).active = on


static func layers_on(soldier: Node3D) -> bool:
	var sk := soldier.get_node_or_null("Skeleton3D") as Skeleton3D
	if sk == null:
		return false
	for c in sk.get_children():
		if c is SkeletonModifier3D and not (c as SkeletonModifier3D).active:
			return false
	return true


func _restore(e: Dictionary) -> void:
	var tree: Variant = e["tree"]
	if tree != null and is_instance_valid(tree) and int(e["mode"]) >= 0:
		(tree as AnimationTree).callback_mode_process = int(e["mode"]) as AnimationMixer.AnimationCallbackModeProcess
	if is_instance_valid(e["soldier"]):
		_set_layers(e["soldier"], true)


func _find(soldier: Node) -> int:
	for i in _entries.size():
		if _entries[i]["soldier"] == soldier:
			return i
	return -1


func _exit_tree() -> void:
	for e in _entries:
		_restore(e)
	_entries.clear()
