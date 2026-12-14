extends SceneTree
## Headless self test for D29: scripts/game/anim_reactions.gd (hit reactions and deaths).
## Run: godot --headless --path godot -s res://tests/duet/test_anim_reactions.gd (exits 0 on pass).

const AnimReactions = preload("res://scripts/game/anim_reactions.gd")
const SoldierFactory = preload("res://scripts/game/soldier_factory.gd")
const SoldierBody = preload("res://scripts/game/soldier_body.gd")
const AnimTuning = preload("res://scripts/game/anim_tuning.gd")

var failures := 0
var started: Array[String] = []
var finished: Array[String] = []
var revived_count := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func reactions_of(soldier: Node) -> Node:
	var sk := soldier.get_node_or_null("Skeleton3D")
	if sk == null:
		return null
	for c in sk.get_children():
		if c.is_in_group("anim_reactions"):
			return c
	return null


func reset_pose(sk: Skeleton3D) -> void:
	for i in sk.get_bone_count():
		sk.set_bone_pose_rotation(i, Quaternion.IDENTITY)
		sk.set_bone_pose_position(i, sk.get_bone_rest(i).origin)


func head_up(sk: Skeleton3D) -> Vector3:
	return sk.get_bone_global_pose(sk.find_bone("Head")).basis.y.normalized()


func _run() -> void:
	await process_frame
	# --- Pure maths ---
	check(AnimReactions.death_kind_for(Vector3(0, 0, 1), 0.0, "idle") == "fall_back", "shot from the front falls back")
	check(AnimReactions.death_kind_for(Vector3(0, 0, -1), 0.0, "run") == "fall_forward", "shot from behind falls forward")
	check(AnimReactions.death_kind_for(Vector3(1, 0, 0.2), 0.0, "idle") == "side_right", "shot from the left falls right")
	check(AnimReactions.death_kind_for(Vector3(-1, 0, 0), 0.0, "idle") == "side_left", "shot from the right falls left")
	check(AnimReactions.death_kind_for(Vector3(0, 0, 1), 6.0, "slide") == "slide_stop", "fast slide slides to a stop")
	check(AnimReactions.death_kind_for(Vector3(0, 0, 1), 1.0, "slide") == "fall_back", "slow slide falls")
	check(AnimReactions.flinch_curve(0.0) == 0.0, "flinch starts at zero")
	check(is_equal_approx(AnimReactions.flinch_curve(AnimTuning.REACT_HIT_RISE), 1.0), "flinch peaks after the rise")
	check(AnimReactions.flinch_curve(AnimTuning.REACT_HIT_TIME) == 0.0, "flinch is gone after the hit time")
	check(AnimReactions.flinch_curve(0.15) < AnimReactions.flinch_curve(0.08), "flinch recovers")
	for k in AnimReactions.DEATH_KINDS:
		check(AnimTuning.REACT_DEATH_POSES.has(k), "death pose for " + k)

	# --- A layer on a plain body, driven by hand ---
	var body: Node3D = SoldierBody.new()
	root.add_child(body)
	var sk: Skeleton3D = body.get("skeleton")
	var r: Node = AnimReactions.new()
	sk.add_child(r)
	await process_frame
	r.set("active", false)   # driven by hand below
	r.connect("death_started", func(k: String) -> void: started.append(k))
	r.connect("death_finished", func(k: String) -> void: finished.append(k))
	r.connect("revived", func() -> void: revived_count += 1)
	# Body faces -Z: a shot from the front travels along +Z.
	r.call("play_hit", "Head", Vector3(0, 0, 1), 1.0)
	r.call("advance", AnimTuning.REACT_HIT_RISE)
	var deg: Dictionary = r.call("flinch_degrees")
	check(absf(float(deg.get("Head", 0.0)) - AnimTuning.REACT_HIT_DEG) < 0.01, "head flinch at full strength, got " + str(deg))
	check(float(deg.get("Neck", 0.0)) > 0.0, "flinch spreads to the neck")
	reset_pose(sk)
	r.call("apply_to", sk)
	check(head_up(sk).z > 0.15, "head snaps back from a shot to the face, up " + str(head_up(sk)))
	r.call("advance", AnimTuning.REACT_HIT_TIME)
	check((r.get("hits") as Array).is_empty(), "flinch ends")
	reset_pose(sk)
	r.call("apply_to", sk)
	check(head_up(sk).is_equal_approx(Vector3.UP), "pose back to the clip after the flinch")
	# Hands flinch through the forearm; weak hits do not stagger, heavy ones do.
	r.call("play_hit", "LeftHand", Vector3(1, 0, 0), 0.5)
	check(str((r.get("hits") as Array)[0][0]) == "LeftLowerArm", "hand hits flinch the forearm")
	check(float(r.get("stagger_t")) < 0.0, "weak hit does not stagger")
	r.call("play_hit", "Chest", Vector3(0, 0, 1), 1.6)
	check(float(r.get("stagger_t")) >= 0.0, "heavy hit staggers")
	r.call("advance", AnimTuning.REACT_STAGGER_TIME * 0.5)
	reset_pose(sk)
	r.call("apply_to", sk)
	var hips := sk.get_bone_pose_position(sk.find_bone("Hips"))
	check(hips.z > 0.05, "stagger steps the hips back, got " + str(hips))
	r.call("advance", 1.0)

	# Death, rest pose, fade through body_assembly.
	var ba := FakeAssembly.new()
	ba.add_to_group("body_assembly")
	root.add_child(ba)
	r.call("play_death", Vector3(0, 0, 1), 0.0)
	check(bool(r.call("is_dead")), "dead after play_death")
	check(started == ["fall_back"], "death_started fall_back, got " + str(started))
	r.call("play_hit", "Head", Vector3(0, 0, 1), 1.0)
	check((r.get("hits") as Array).is_empty(), "no flinches while dead")
	r.call("advance", AnimTuning.REACT_DEATH_TIME * 0.5)
	reset_pose(sk)
	r.call("apply_to", sk)
	var mid_y := sk.get_bone_pose_position(sk.find_bone("Hips")).y
	check(mid_y < 0.9 and mid_y > 0.16, "halfway down, got " + str(mid_y))
	r.call("advance", AnimTuning.REACT_DEATH_TIME)
	check(finished == ["fall_back"], "death_finished once, got " + str(finished))
	reset_pose(sk)
	r.call("apply_to", sk)
	var rest_y := sk.get_bone_pose_position(sk.find_bone("Hips")).y
	check(absf(rest_y - 0.16) < 0.01, "lying at rest, hips at " + str(rest_y))
	var chest_up := sk.get_bone_global_pose(sk.find_bone("Chest")).basis.y.normalized()
	check(chest_up.z > 0.9, "lying on the back, chest up " + str(chest_up))
	r.call("advance", AnimTuning.REACT_FADE_DELAY + 0.1)
	check(bool(r.get("faded")) and ba.taken.has(body), "body handed to body_assembly after the fade delay")
	r.call("revive")
	check(not bool(r.call("is_dead")) and revived_count == 1, "revive")
	r.call("play_death", Vector3(0, 0, -1), 0.0)
	check(str(r.get("death_kind")) == "fall_forward", "fall forward from behind")
	r.call("revive")
	body.queue_free()
	ba.queue_free()

	# --- Wiring: the manager part, the controller's dead key, damage signals, game_events ---
	var world := Node3D.new()
	root.add_child(world)
	var events := FakeEvents.new()
	events.add_to_group("game_events")
	world.add_child(events)
	var manager: Node = AnimReactions.new()
	world.add_child(manager)
	var factory: Node = SoldierFactory.new()
	world.add_child(factory)
	var carrier := DamageOwner.new()
	world.add_child(carrier)
	var soldier: Node3D = factory.call("attach_to", carrier, "red")
	for i in 4:
		await process_frame
	check(bool(manager.get("manager")), "PARTS instance runs as the manager")
	var lr := reactions_of(soldier)
	check(lr != null, "manager gave the soldier a reactions layer")
	if lr != null:
		var skc: Skeleton3D = soldier.get_node("Skeleton3D")
		var aim_i := -1
		for c in skc.get_children():
			if c.is_in_group("anim_aim"):
				aim_i = c.get_index()
		check(lr.get_index() > aim_i, "reactions run after AnimAim")
		var head_pos: Vector3 = skc.global_transform * skc.get_bone_global_pose(skc.find_bone("Head")).origin
		carrier.damaged.emit(35.0, null, head_pos, true)
		var hits: Array = lr.get("hits")
		check(hits.size() == 1 and str(hits[0][0]) == "Head" and is_equal_approx(float(hits[0][2]), 1.0),
			"damaged signal flinches the head at strength 1, got " + str(hits))
		var shooter := Node3D.new()
		world.add_child(shooter)
		shooter.position = Vector3(0, 1.5, -5)
		events.shot_hit.emit(shooter, carrier, false)
		check((lr.get("hits") as Array).size() == 2, "game_events shot_hit on the carrier flinches")
		events.shot_hit.emit(shooter, shooter, false)
		check((lr.get("hits") as Array).size() == 2, "shot_hit on someone else is ignored")
		carrier.died.emit(null)
		check(bool(lr.call("is_dead")), "died signal plays a death")
		lr.call("revive")
		# The controller's dead key.
		var ctrl: Node = null
		for c in soldier.get_children():
			if c is AnimationTree:
				ctrl = c
		check(ctrl != null, "soldier has a controller")
		if ctrl != null:
			# The soldier follows its carrier, so the dead key comes in through the carrier's anim_inputs meta.
			carrier.set_meta("anim_inputs", {"dead": true})
			for i in 4:
				await process_frame
			check(bool(lr.call("is_dead")), "anim state dead starts a death")
			carrier.set_meta("anim_inputs", {"dead": false})
			for i in 4:
				await process_frame
			check(not bool(lr.call("is_dead")), "anim state alive revives")
	world.queue_free()
	await process_frame
	print("test_anim_reactions: " + ("PASS" if failures == 0 else "FAIL (" + str(failures) + ")"))
	quit(0 if failures == 0 else 1)


class FakeAssembly:
	extends Node
	var taken: Array = []

	func disassemble(n: Node3D, _seconds: float = 1.0) -> void:
		taken.append(n)


class FakeEvents:
	extends Node
	signal shot_hit(shooter: Node, target: Node, headshot: bool)


class DamageOwner:
	extends Node3D
	signal damaged(amount: float, source: Node, hit_pos: Vector3, headshot: bool)
	signal died(source: Node)
