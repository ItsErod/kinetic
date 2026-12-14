extends SceneTree
## Headless gate test for D28: builds a first person style body and a factory soldier, feeds every animation state
## through the anim state contract and checks that each state plays, every bone stays finite and inside a sane box,
## the procedural layers stay quiet when nothing happens, and both teams and every armor piece build.
## Run: godot --headless --path godot -s res://tests/duet/test_anim_all_states.gd (exits 0 on pass).

const AnimTuning = preload("res://scripts/game/anim_tuning.gd")
const AnimController = preload("res://scripts/game/anim_controller.gd")
const SoldierBody = preload("res://scripts/game/soldier_body.gd")
const SoldierArmor = preload("res://scripts/game/soldier_armor.gd")
const SoldierFactory = preload("res://scripts/game/soldier_factory.gd")
const Viewer = preload("res://scripts/game/anim_debug_viewer.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func manual(body: Node3D) -> AnimationTree:
	var ac: AnimationTree = SoldierFactory.controller_of(body)
	ac.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	ac.set_process(false)
	return ac


func feed(ac: AnimationTree, inputs: Dictionary, frames: int) -> void:
	for i in frames:
		ac.call("update", inputs, 1.0 / 60.0)
		ac.advance(1.0 / 60.0)
		await process_frame


## Every drawn bone (read from its attachment) is finite and within 1.5 m sideways and 2.3 m up of the body root.
func pose_ok(body: Node3D, label: String) -> bool:
	var sk: Skeleton3D = body.get("skeleton")
	var inv := body.global_transform.affine_inverse()
	for i in sk.get_bone_count():
		var att := sk.get_node_or_null(sk.get_bone_name(i) + "Part") as Node3D
		if att == null:
			continue
		var p := inv * att.global_position
		if not p.is_finite() or absf(p.x) > 1.5 or absf(p.z) > 1.5 or p.y < -0.6 or p.y > 2.3:
			print("  " + label + ": bone " + sk.get_bone_name(i) + " at " + str(p))
			return false
		if not att.global_basis.is_finite():
			print("  " + label + ": bone " + sk.get_bone_name(i) + " basis not finite")
			return false
	return true


func run_states(body: Node3D, label: String) -> void:
	var ac := manual(body)
	var list: Array = ac.call("states")
	check(list.size() == AnimTuning.STATES.size(), label + ": every state in the library, got " + str(list.size()))
	for s in AnimTuning.STATES:
		var inputs: Dictionary = Viewer.inputs_for(s)
		inputs["look_pitch"] = 0.4
		inputs["aim_amount"] = 0.5
		ac.call("force_state", s)
		await feed(ac, inputs, 20)
		check(str(ac.get("state")) == s, label + ": plays " + s + ", got " + str(ac.get("state")))
		check(pose_ok(body, label + " " + s), label + ": sane pose in " + s)
		var len := float(ac.call("clip_length", s))
		check(len > 0.0 and len < 10.0, label + ": " + s + " has a clip length, got " + str(len))
	ac.call("force_state", "")
	# Driven by inputs alone (no forcing), every state the picker can reach plays.
	for s in ["idle", "walk", "sprint", "crouch", "slide", "slide_kick", "jump", "fall", "wallrun_left",
			"wallrun_right", "mantle", "vault", "ledge_hang"]:
		await feed(ac, Viewer.inputs_for(s), 12)
		check(str(ac.get("state")) == s, label + ": inputs reach " + s + ", got " + str(ac.get("state")))
		check(pose_ok(body, label + " picked " + s), label + ": sane pose when picked " + s)


func _run() -> void:
	await process_frame
	# First person style body: a SoldierBody with its own controller on layer 19.
	var fp: Node3D = SoldierBody.new()
	fp.call("set_visual_layer", AnimTuning.BODY_LAYER_FIRST_PERSON)
	var fac: AnimationTree = AnimController.new()
	fac.set("load_external", false)
	fp.add_child(fac)
	root.add_child(fp)
	fp.call("set_first_person", true)
	await process_frame
	await run_states(fp, "fp body")

	# Factory soldiers, both teams and neutral.
	var factory: Node = SoldierFactory.new()
	root.add_child(factory)
	var x := 2.0
	for team in ["red", "blue", ""]:
		var s: Node3D = factory.call("build_soldier", team)
		s.position = Vector3(x, 0, 0)
		x += 2.0
		SoldierFactory.controller_of(s).set("load_external", false)
		root.add_child(s)
		await process_frame
		await run_states(s, "soldier " + (team if team != "" else "neutral"))

	# Every armor piece builds and stays within budget on a soldier.
	var kit: Node3D = factory.call("build_soldier", "red")
	root.add_child(kit)
	for slot in SoldierArmor.SLOTS:
		for id in SoldierArmor.ids(slot):
			check(bool(kit.call("set_armor", slot, id)), "armor " + slot + " " + id + " builds")
	var tris := int(kit.call("tri_count"))
	check(tris >= 6000 and tris <= 20000, "soldier triangles in budget, got " + str(tris))

	# Idle with nothing happening: the parkour and aim layers add nothing.
	var calm: Node3D = factory.call("build_soldier", "blue")
	root.add_child(calm)
	var cac := manual(calm)
	await feed(cac, {"speed": 0.0, "on_floor": true}, 30)
	var aim: Node = SoldierFactory.aim_of(calm)
	var am: Dictionary = aim.get("amounts")
	check(float(am.get("aim", 1.0)) == 0.0 and float(am.get("kick", 1.0)) == 0.0, "aim layer quiet at idle")
	var parkour: Node = null
	for c in (calm.get("skeleton") as Node).get_children():
		if c.is_in_group("anim_parkour"):
			parkour = c
	check(parkour != null, "parkour layer present")
	if parkour != null:
		var la: Dictionary = parkour.get("last_amounts")
		var total := 0.0
		for k in la:
			if la[k] is float or la[k] is int:
				total += absf(float(la[k]))
		check(total < 0.001, "parkour layer quiet at idle, got " + str(la))

	print("test_anim_all_states: " + ("PASS" if failures == 0 else "FAIL (" + str(failures) + ")"))
	quit(0 if failures == 0 else 1)
