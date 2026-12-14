extends SkeletonModifier3D
## KINETIC hit reactions and deaths (D29): an additive layer on the soldier skeleton (game/soldier_body.gd) that runs
## after the clips, the parkour layer and AnimAim.
##   play_hit(bone, direction, strength): a flinch on the hit bone and its parents (AnimTuning.REACT_SPREAD), pushed
##     along the hit direction (world space, the way the shot travelled), scaled by strength, gone after
##     REACT_HIT_TIME. Strength REACT_STAGGER_MIN or more also staggers the hips and spine.
##   play_death(direction, speed): falls back, forward, or to a side from the direction, or slides to a stop when the
##     soldier was sliding fast, and lies in a rest pose (REACT_DEATH_POSES). REACT_FADE_DELAY later it asks the
##     node in group "body_assembly" (D32) to disassemble the body when one exists.
##   is_dead(), revive().
## Wiring: PARTS entry "res://scripts/game/anim_reactions.gd". Added anywhere but under a Skeleton3D it runs as the
## manager: it puts a reactions layer on every third person soldier (meta "third_person", set by
## game/soldier_factory.gd) and on each new one from soldier_built. attach_to_soldier(soldier) does one by hand.
## Under a Skeleton3D (after AnimAim) it is the layer, and it listens by itself:
##   the controller's last_inputs (the player anim state contract): dead true starts a death, false revives;
##   the soldier's carrier (the body's parent, as game/soldier_factory.gd attach_to sets it) and its children:
##     "damaged" (hit point, amount, headshot, source taken from the arguments) and "died";
##   game_events shot_hit(shooter, target, headshot) when target is the carrier.
## Signals: hit_played(bone, strength), death_started(kind), death_finished(kind), revived.
## Joins group "anim_reactions".

signal hit_played(bone: String, strength: float)
signal death_started(kind: String)
signal death_finished(kind: String)
signal revived

const AnimTuning = preload("res://scripts/game/anim_tuning.gd")

const DEATH_KINDS: Array[String] = ["fall_back", "fall_forward", "side_left", "side_right", "slide_stop"]

var controller: Node = null
## The node that carries the soldier (its damage and death signals are used). Found on ready when null.
var carrier: Node = null
## Active flinches: [bone, axis (body space), strength, age].
var hits: Array = []
var stagger_t := -1.0
var stagger_strength := 0.0
var death_kind := ""
var death_t := 0.0          ## 0 to 1 while falling, 1 lying
var faded := false
var last_hit_dir := Vector3.FORWARD

var _dead := false
var _fade_wait := -1.0
var _finished_sent := false
var _seen_updates := -1
var _was_input_dead := false
var _hooked: Array[String] = []


func _init() -> void:
	name = "AnimReactions"
	add_to_group("anim_reactions")


## True for the PARTS instance that hands layers out instead of posing a skeleton.
var manager := false


func _ready() -> void:
	if not (get_parent() is Skeleton3D):
		manager = true
		active = false
		remove_from_group("anim_reactions")
		add_to_group("anim_reactions_manager")
		set_process(true)
		return
	_hook.call_deferred()


func _process(_delta: float) -> void:
	if not manager:
		return
	for f in get_tree().get_nodes_in_group("soldier_factory"):
		var fac := f as Node
		if fac.has_signal("soldier_built") and not fac.is_connected("soldier_built", _on_soldier_built):
			fac.connect("soldier_built", _on_soldier_built)
	for b in get_tree().get_nodes_in_group("soldier_bodies"):
		var body := b as Node
		if body.has_meta("third_person") and not body.has_meta("anim_reactions"):
			_give(body)


func _on_soldier_built(body: Node, _team: String) -> void:
	_give(body)


func _give(body: Node) -> void:
	body.set_meta("anim_reactions", true)
	attach_to_soldier(body)


## Adds a reactions layer to a soldier built by game/soldier_factory.gd (after its AnimAim). Returns it.
static func attach_to_soldier(soldier: Node) -> Node:
	var sk := soldier.get_node_or_null("Skeleton3D") as Skeleton3D
	if sk == null:
		return null
	for c in sk.get_children():
		if c.is_in_group("anim_reactions"):
			return c
	var r: Node = load("res://scripts/game/anim_reactions.gd").new()
	sk.add_child(r)
	return r


# --- Public API ---

func play_hit(bone_name: String, direction: Vector3, strength: float) -> void:
	if _dead:
		return
	var s := clampf(strength, 0.0, AnimTuning.REACT_STRENGTH_MAX)
	if s <= 0.0:
		return
	var bone := bone_name if AnimTuning.REACT_SPREAD.has(bone_name) else _nearest_reacting(bone_name)
	var dir := direction.normalized() if direction.length() > 0.001 else last_hit_dir
	last_hit_dir = dir
	var local := _to_body(dir)
	local.y = 0.0
	if local.length() < 0.001:
		local = Vector3.BACK
	# The bone tips away from the shooter: rotate about the axis perpendicular to up and the push direction.
	var axis := Vector3.UP.cross(local.normalized()).normalized()
	hits.append([bone, axis, s, 0.0])
	if hits.size() > 6:
		hits.pop_front()
	if s >= AnimTuning.REACT_STAGGER_MIN:
		stagger_t = 0.0
		stagger_strength = s
	hit_played.emit(bone, s)


func play_death(direction: Vector3, speed: float) -> void:
	if _dead:
		return
	_dead = true
	hits.clear()
	stagger_t = -1.0
	var dir := direction.normalized() if direction.length() > 0.001 else last_hit_dir
	death_kind = death_kind_for(_to_body(dir), speed, _state())
	death_t = 0.0
	faded = false
	_finished_sent = false
	_fade_wait = -1.0
	death_started.emit(death_kind)


func is_dead() -> bool:
	return _dead


func revive() -> void:
	if not _dead:
		return
	_dead = false
	death_kind = ""
	death_t = 0.0
	faded = false
	_fade_wait = -1.0
	hits.clear()
	stagger_t = -1.0
	revived.emit()


## Which death plays: dir is the shot's travel in body space (the body faces -Z), state the controller state.
static func death_kind_for(dir_body: Vector3, speed: float, state: String) -> String:
	if state == "slide" and speed >= AnimTuning.REACT_SLIDE_SPEED:
		return "slide_stop"
	var d := Vector3(dir_body.x, 0.0, dir_body.z)
	if d.length() < 0.001:
		return "fall_back"
	d = d.normalized()
	if absf(d.x) > absf(d.z):
		return "side_right" if d.x > 0.0 else "side_left"
	# Travelling toward +Z (into the chest from the front) knocks the body back.
	return "fall_back" if d.z > 0.0 else "fall_forward"


## Flinch weight over a hit's age: a quick rise, then an ease out to zero at REACT_HIT_TIME.
static func flinch_curve(age: float) -> float:
	if age <= 0.0 or age >= AnimTuning.REACT_HIT_TIME:
		return 0.0
	if age < AnimTuning.REACT_HIT_RISE:
		return age / AnimTuning.REACT_HIT_RISE
	var k := (age - AnimTuning.REACT_HIT_RISE) / (AnimTuning.REACT_HIT_TIME - AnimTuning.REACT_HIT_RISE)
	return (1.0 - k) * (1.0 - k)


## Degrees each bone turns right now from the active flinches (for tests and debug readouts).
func flinch_degrees() -> Dictionary:
	var out := {}
	for h in hits:
		var w := flinch_curve(float(h[3])) * float(h[2]) * AnimTuning.REACT_HIT_DEG
		var spread: Dictionary = AnimTuning.REACT_SPREAD.get(str(h[0]), {})
		for b in spread:
			out[b] = float(out.get(b, 0.0)) + w * float(spread[b])
	return out


## Advances the layer by delta (the modifier calls it each pose update; tests can call it).
func advance(delta: float) -> void:
	for h in hits:
		h[3] = float(h[3]) + delta
	while not hits.is_empty() and float(hits[0][3]) >= AnimTuning.REACT_HIT_TIME:
		hits.pop_front()
	if stagger_t >= 0.0:
		stagger_t += delta
		if stagger_t >= AnimTuning.REACT_STAGGER_TIME:
			stagger_t = -1.0
	if _dead:
		death_t = minf(1.0, death_t + delta / AnimTuning.REACT_DEATH_TIME)
		if death_t >= 1.0 and not _finished_sent:
			_finished_sent = true
			_fade_wait = AnimTuning.REACT_FADE_DELAY
			death_finished.emit(death_kind)
		if _fade_wait >= 0.0 and not faded:
			_fade_wait -= delta
			if _fade_wait < 0.0:
				_fade()


# --- Modifier ---

func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var inp := _inputs()
	delta = _step(delta)
	var input_dead := bool(inp.get("dead", false))
	if input_dead and not _was_input_dead and not _dead:
		play_death(last_hit_dir, float(inp.get("speed", 0.0)))
	elif not input_dead and _was_input_dead and _dead:
		revive()
	_was_input_dead = input_dead
	advance(delta)
	apply_to(sk)


## Writes the current reactions onto a skeleton's pose (after whatever the clips wrote).
func apply_to(sk: Skeleton3D) -> void:
	if _dead:
		_apply_death(sk)
		return
	for h in hits:
		var w := flinch_curve(float(h[3])) * float(h[2]) * deg_to_rad(AnimTuning.REACT_HIT_DEG)
		if w == 0.0:
			continue
		var axis: Vector3 = h[1]
		var spread: Dictionary = AnimTuning.REACT_SPREAD.get(str(h[0]), {})
		for b in spread:
			_add_rot_axis(sk, str(b), axis, w * float(spread[b]))
	if stagger_t >= 0.0:
		var k := sin(PI * stagger_t / AnimTuning.REACT_STAGGER_TIME) * clampf(stagger_strength, 0.0, 1.5)
		var hi := sk.find_bone("Hips")
		if hi >= 0:
			var back := Vector3(last_hit_dir.x, 0.0, last_hit_dir.z)
			var local := _to_body(back)
			local.y = 0.0
			if local.length() > 0.001:
				var push := local.normalized() * AnimTuning.REACT_STAGGER_BACK * k
				sk.set_bone_pose_position(hi, sk.get_bone_pose_position(hi) + push)
		_add_rot_axis(sk, "Spine", Vector3.RIGHT, -deg_to_rad(AnimTuning.REACT_STAGGER_DEG) * k)


func _apply_death(sk: Skeleton3D) -> void:
	var pose: Dictionary = AnimTuning.REACT_DEATH_POSES.get(death_kind, {})
	if pose.is_empty():
		return
	var w := _ease(death_t)
	var hi := sk.find_bone("Hips")
	if hi >= 0 and pose.has("hips"):
		sk.set_bone_pose_position(hi, sk.get_bone_pose_position(hi).lerp(pose["hips"], w))
	for b in pose:
		if b == "hips":
			continue
		var i := sk.find_bone(str(b))
		if i < 0:
			continue
		var target := Quaternion.from_euler((pose[b] as Vector3) * (PI / 180.0))
		sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(target, w))
	# Bones the pose does not name relax to rest.
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		if not pose.has(n):
			sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(Quaternion.IDENTITY, w))


# --- Signals in ---

func _hook() -> void:
	if not is_inside_tree():
		return
	if carrier == null:
		var sk := get_skeleton()
		var soldier: Node = sk.get_parent() if sk != null else null
		if soldier != null:
			carrier = soldier.get_parent()
			if carrier == get_tree().root:
				carrier = soldier
	if carrier != null:
		var nodes: Array[Node] = [carrier]
		for c in carrier.get_children():
			nodes.append(c)
		for n in nodes:
			_connect(n, "damaged", _on_damaged)
			_connect(n, "died", _on_died)
	var ge := get_tree().get_first_node_in_group("game_events")
	if ge != null:
		_connect(ge, "shot_hit", _on_shot_hit)


func _connect(n: Node, sig: String, cb: Callable) -> void:
	if not n.has_signal(sig) or n.is_connected(sig, cb):
		return
	n.connect(sig, cb)
	_hooked.append(str(n.name) + ":" + sig)


## Any damaged signal: reads a Vector3 hit point, the first float as damage, a bool as headshot, a Node3D source.
func _on_damaged(...args: Array) -> void:
	var amount := AnimTuning.REACT_DAMAGE_FULL
	var point := Vector3.INF
	var headshot := false
	var source: Node3D = null
	var got_amount := false
	for a in args:
		if a is float and not got_amount:
			amount = a
			got_amount = true
		elif a is Vector3:
			point = a
		elif a is bool:
			headshot = a
		elif a is Node3D and a != carrier:
			source = a
	var chest := _bone_world("Chest")
	var dir := last_hit_dir
	if source != null and is_instance_valid(source):
		dir = chest - source.global_position
	elif point != Vector3.INF:
		dir = chest - point
	var bone := "Head" if headshot else (_nearest_bone(point) if point != Vector3.INF else "Chest")
	play_hit(bone, dir, amount / AnimTuning.REACT_DAMAGE_FULL)


func _on_died(..._args: Array) -> void:
	var inp := _inputs()
	play_death(last_hit_dir, float(inp.get("speed", 0.0)))


func _on_shot_hit(shooter: Node, target: Node, headshot: bool) -> void:
	if target == null or target != carrier:
		return
	var dir := last_hit_dir
	if shooter is Node3D:
		dir = _bone_world("Chest") - (shooter as Node3D).global_position
	play_hit("Head" if headshot else "Chest", dir, 1.0)


# --- Helpers ---

func _inputs() -> Dictionary:
	if controller == null or not is_instance_valid(controller):
		controller = null
		var sk := get_skeleton()
		if sk != null and sk.get_parent() != null:
			for c in sk.get_parent().get_children():
				if c is AnimationTree and "last_inputs" in c:
					controller = c
	if controller != null:
		var li: Variant = controller.get("last_inputs")
		if li is Dictionary:
			return li
	return {}


func _state() -> String:
	if controller != null and "state" in controller:
		return str(controller.get("state"))
	return ""


func _step(delta: float) -> float:
	if controller != null and "update_count" in controller:
		var n := int(controller.get("update_count"))
		if n == _seen_updates:
			return 0.0
		_seen_updates = n
		return float(controller.get("last_delta"))
	return delta


func _to_body(world_dir: Vector3) -> Vector3:
	var sk := get_skeleton()
	var soldier := sk.get_parent() as Node3D if sk != null else null
	if soldier != null and soldier.is_inside_tree():
		return soldier.global_basis.orthonormalized().inverse() * world_dir
	return world_dir


func _bone_world(bone: String) -> Vector3:
	var sk := get_skeleton()
	if sk == null or not sk.is_inside_tree():
		return Vector3.ZERO
	var i := sk.find_bone(bone)
	if i < 0:
		return sk.global_position
	return sk.global_transform * sk.get_bone_global_pose(i).origin


func _nearest_bone(point: Vector3) -> String:
	var best := "Chest"
	var best_d := INF
	for b in AnimTuning.REACT_SPREAD:
		var d := _bone_world(str(b)).distance_squared_to(point)
		if d < best_d:
			best_d = d
			best = str(b)
	return best


## Hands and feet flinch through the limb above them.
static func _nearest_reacting(bone: String) -> String:
	match bone:
		"LeftHand":
			return "LeftLowerArm"
		"RightHand":
			return "RightLowerArm"
		"LeftFoot":
			return "LeftLowerLeg"
		"RightFoot":
			return "RightLowerLeg"
		"LeftShoulder", "RightShoulder":
			return "Chest"
	return "Chest"


static func _add_rot_axis(sk: Skeleton3D, bone: String, axis: Vector3, angle: float) -> void:
	var i := sk.find_bone(bone)
	if i < 0 or angle == 0.0:
		return
	# axis is in body space; the bone's parent frame is close enough to body space for small additive turns.
	var pg := Basis.IDENTITY
	var p := sk.get_bone_parent(i)
	if p >= 0:
		pg = sk.get_bone_global_pose(p).basis.orthonormalized()
	var local_axis := (pg.inverse() * axis).normalized()
	var q := Quaternion(local_axis, angle)
	sk.set_bone_pose_rotation(i, q * sk.get_bone_pose_rotation(i))


## Falls start slow (the body tips) and speed up into the floor.
static func _ease(t: float) -> float:
	return pow(clampf(t, 0.0, 1.0), 1.6)


func _fade() -> void:
	faded = true
	if not is_inside_tree():
		return
	var sk := get_skeleton()
	var soldier: Node = sk.get_parent() if sk != null else null
	var ba := get_tree().get_first_node_in_group("body_assembly")
	if ba != null and soldier != null and ba.has_method("disassemble"):
		ba.call("disassemble", soldier)
