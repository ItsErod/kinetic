extends SceneTree
## Headless self test for scripts/game/anim_controller.gd and scripts/game/anim_clips.gd.
## Run: godot --headless --path godot -s res://tests/duet/test_anim_controller.gd (exits 0 on pass).

const SoldierBody = preload("res://scripts/game/soldier_body.gd")
const AnimController = preload("res://scripts/game/anim_controller.gd")
const AnimClips = preload("res://scripts/game/anim_clips.gd")
const AnimTuning = preload("res://scripts/game/anim_tuning.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func step(ac: AnimationTree, frames: int) -> void:
	for i in frames:
		ac.advance(1.0 / 60.0)


func _run() -> void:
	await process_frame
	# Pure state picking.
	check(AnimController.pick_state({}) == "idle", "no inputs is idle")
	check(AnimController.pick_state({"speed": 3.0}) == "walk", "walk")
	check(AnimController.pick_state({"speed": 9.0}) == "sprint", "sprint")
	check(AnimController.pick_state({"speed": 3.0, "crouched": true}) == "crouch", "crouch")
	check(AnimController.pick_state({"speed": 9.0, "sliding": true, "crouched": true}) == "slide", "slide wins")
	check(AnimController.pick_state({"on_floor": false, "vertical_speed": 5.0}) == "jump", "jump while rising")
	check(AnimController.pick_state({"on_floor": false, "vertical_speed": -3.0}) == "fall", "fall")
	check(AnimController.pick_state({"on_floor": false, "wallrunning": true, "wallrun_side": -1.0}) == "wallrun_left", "wallrun left")
	check(AnimController.pick_state({"on_floor": false, "wallrunning": true, "wallrun_side": 1.0}) == "wallrun_right", "wallrun right")
	check(AnimController.pick_state({"mantle": true, "mantle_height": 0.9}) == "vault", "low ledge vaults")
	check(AnimController.pick_state({"mantle": true, "mantle_height": 1.8}) == "mantle", "high ledge mantles")
	check(AnimController.pick_state({"ledge_hang": true, "on_floor": false}) == "ledge_hang", "ledge hang")
	# Player anim state contract keys.
	check(AnimController.pick_state({"speed": 5.0, "sprinting": true}) == "sprint", "contract sprinting")
	check(AnimController.pick_state({"speed": 9.0, "sprinting": false}) == "walk", "contract not sprinting")
	check(AnimController.pick_state({"on_floor": false, "vel_local": Vector3(0, 5, 0)}) == "jump", "contract vel_local rise")
	check(AnimController.pick_state({"on_floor": false, "vel_local": Vector3(0, -5, 0)}) == "fall", "contract vel_local fall")
	check(AnimController.pick_state({"mantling": true}) == "mantle", "contract mantling")
	check(AnimController.pick_state({"vaulting": true, "mantling": false}) == "vault", "contract vaulting")
	check(AnimController.pick_state({"on_floor": false, "wallrun_side": -1.0}) == "wallrun_left", "contract wallrun_side")
	check(AnimController.pick_state({"on_floor": true, "wallrun_side": 0.0, "speed": 3.0}) == "walk", "wallrun_side 0")
	check(AnimController.pick_state({"ledge": true}) == "ledge_hang", "optional ledge key")
	check(AnimController.cycle_rate("walk", AnimTuning.WALK_CYCLE_SPEED) == 1.0, "walk rate 1 at cycle speed")
	check(AnimController.cycle_rate("crouch", 0.0) == 0.0, "crouch holds still when stopped")
	check(AnimController.map_bone("mixamorig:LeftForeArm") == "LeftLowerArm", "mixamo alias")

	# Every clip keys every bone plus the hips position.
	var lib := AnimClips.build_library()
	for s in ["idle", "walk", "sprint", "crouch", "slide", "jump", "fall", "land", "wallrun_left", "wallrun_right",
			"mantle", "vault", "ledge_hang"]:
		check(lib.has_animation(s), "clip " + s)
		if lib.has_animation(s):
			check(lib.get_animation(s).get_track_count() == SoldierBody.BONE_COUNT + 1, "tracks in " + s)

	var body: Node3D = SoldierBody.new()
	root.add_child(body)
	var ac = AnimController.new()
	ac.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	body.add_child(ac)
	await process_frame
	check(ac.is_in_group("anim_controllers"), "joins group anim_controllers")
	check(ac.external_loaded.is_empty(), "no external clips without the local folder")
	step(ac, 10)
	check(ac.current_node() == "idle", "starts in idle, got " + ac.current_node())
	var sk: Skeleton3D = body.skeleton
	var hips := sk.find_bone("Hips")
	var changes: Array = []
	ac.state_changed.connect(func(a: String, b: String) -> void: changes.append(b))

	# Crouch lowers the hips and crossfades.
	ac.update({"speed": 2.0, "crouched": true}, 1.0 / 60.0)
	step(ac, 2)
	var w: Dictionary = ac.blend_weights()
	check(w.has("crouch") and w.has("idle"), "mid fade shows both weights " + str(w))
	step(ac, 30)
	check(ac.current_node() == "crouch", "crouch node")
	check(sk.get_bone_pose_position(hips).y < 0.8, "crouch lowers the hips, got %.2f" % sk.get_bone_pose_position(hips).y)

	# Every state plays and moves bones.
	for s in ac.states():
		ac.force_state(s)
		step(ac, 40)
		check(ac.current_node() == s, "state %s plays (got %s)" % [s, ac.current_node()])
	ac.force_state("")

	# Air then landing plays land, then locomotion.
	ac.force_state("")
	for i in 20:
		ac.update({"on_floor": false, "vertical_speed": -6.0}, 1.0 / 60.0)
		step(ac, 1)
	check(ac.state == "fall", "falling")
	ac.update({"on_floor": true, "speed": 3.0}, 1.0 / 60.0)
	check(ac.state == "land", "lands, got " + ac.state)
	for i in 30:
		ac.update({"on_floor": true, "speed": 3.0}, 1.0 / 60.0)
		step(ac, 1)
	check(ac.state == "walk", "walk after landing, got " + ac.state)
	check(changes.has("land") and changes.has("fall"), "state_changed fires")

	# Seek and speed.
	ac.force_state("ledge_hang")
	step(ac, 30)
	ac.debug_speed = 0.0
	ac.seek(0.4)
	step(ac, 2)
	check(absf(ac.play_position() - 0.4) < 0.05, "seek moves the play position, got %.3f" % ac.play_position())
	ac.debug_speed = 1.0
	ac.force_state("")

	# Duck typed inputs from a body with ability children.
	var fake := CharacterBody3D.new()
	fake.velocity = Vector3(5, 0, 0)
	var slide := Node.new()
	slide.set_script(_slide_script())
	fake.add_child(slide)
	root.add_child(fake)
	var inp: Dictionary = AnimController.inputs_from(fake)
	check(absf(float(inp["speed"]) - 5.0) < 0.01, "inputs speed")
	check(bool(inp.get("sliding", false)), "inputs sliding")
	check(inp.has("vel_local") and inp.has("sprinting") and float(inp["wallrun_side"]) == 0.0, "duck typed contract keys")
	var contract := Node.new()
	contract.set_script(_contract_script())
	root.add_child(contract)
	check(bool(AnimController.inputs_from(contract).get("sliding", false)), "get_anim_state is used when present")
	contract.queue_free()
	fake.set_meta("anim_state", "vault")
	check(str(AnimController.inputs_from(fake).get("state", "")) == "vault", "meta forces a state")

	# Pushed state (soldier_factory path) drives _process when nothing is followed.
	ac.force_state("")
	ac.set_anim_state({"speed": 9.0, "sprinting": true})
	ac.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	await process_frame
	await process_frame
	check(ac.state == "sprint", "set_anim_state drives the controller, got " + ac.state)
	check(body.call("set_anim_state", {"speed": 0.0}), "soldier body forwards set_anim_state")
	await process_frame
	await process_frame
	check(ac.state == "idle", "body forwarded state, got " + ac.state)
	ac.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

	# External clip loader: a saved Animation with a mixamo style track path.
	DirAccess.make_dir_recursive_absolute("user://anim_test")
	var ext := Animation.new()
	ext.length = 0.5
	var t := ext.add_track(Animation.TYPE_ROTATION_3D)
	ext.track_set_path(t, NodePath("Armature/Skeleton3D:mixamorig_LeftUpLeg"))
	ext.rotation_track_insert_key(t, 0.0, Quaternion(Vector3.RIGHT, 0.5))
	var t2 := ext.add_track(Animation.TYPE_SCALE_3D)
	ext.track_set_path(t2, NodePath("Armature/Skeleton3D:mixamorig_Hips"))
	ext.scale_track_insert_key(t2, 0.0, Vector3.ONE)
	ResourceSaver.save(ext, "user://anim_test/walk.tres")
	var got: Array = ac.load_external_clips("user://anim_test")
	check(got == ["walk"], "loader swaps walk, got " + str(got))
	var walk: Animation = ac.get_animation_library("").get_animation("walk")
	check(walk.get_track_count() == 1 and str(walk.track_get_path(0)) == "Skeleton3D:LeftUpperLeg", "loader remaps tracks")
	check(walk.loop_mode == Animation.LOOP_LINEAR, "loaded cycle loops")
	check(ac.states().size() == 13, "machine rebuilt with every state")
	DirAccess.remove_absolute("user://anim_test/walk.tres")
	body.queue_free()
	fake.queue_free()
	await process_frame
	if failures == 0:
		print("PASS test_anim_controller")
	quit(1 if failures > 0 else 0)


func _contract_script() -> GDScript:
	var g := GDScript.new()
	g.source_code = "extends Node\nfunc get_anim_state() -> Dictionary:\n\treturn {\"sliding\": true, \"speed\": 8.0}\n"
	g.reload()
	return g


func _slide_script() -> GDScript:
	var g := GDScript.new()
	g.source_code = "extends Node\nvar sliding := true\n"
	g.reload()
	return g
