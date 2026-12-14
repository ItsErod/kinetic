extends SceneTree
## Headless self test for scripts/game/fp_body.gd.
## Run: godot --headless --path godot -s res://tests/duet/test_fp_body.gd (exits 0 on pass).

const FpBody = preload("res://scripts/game/fp_body.gd")
const AnimTuning = preload("res://scripts/game/anim_tuning.gd")

const DT := 1.0 / 60.0

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func _script(src: String) -> GDScript:
	var g := GDScript.new()
	g.source_code = src
	g.reload()
	return g


func fake_player() -> Node3D:
	var p := Node3D.new()
	p.set_script(_script("extends Node3D\nvar head := Node3D.new()\nvar camera := Camera3D.new()\nvar velocity := Vector3.ZERO\nvar crouched := false\nvar grounded := true\nfunc _init() -> void:\n\tadd_to_group(\"player\")\n\thead.name = \"Head\"\n\thead.position.y = 1.6\n\tadd_child(head)\n\thead.add_child(camera)\nfunc is_on_floor() -> bool:\n\treturn grounded\n"))
	return p


## Drives the controller and the first-person body by hand for n frames.
func sim(fp: Node, n: int, watch: Callable = Callable()) -> void:
	var ac: AnimationTree = fp.get("controller")
	for i in n:
		ac.call("update", ac.call("inputs_from", fp.get("player")), DT)
		ac.advance(DT)
		fp.call("tick", DT)
		if watch.is_valid():
			watch.call()


func _run() -> void:
	await process_frame
	# Pure offset solve: standing lines the eye up, a big drop pushes the body back instead of into the floor.
	var o: Vector3 = FpBody.solve_offset(Vector3(0, 1.62, -0.07), Vector3(0, 1.6, 0))
	check(absf(o.y + 0.02) < 0.001 and absf(o.z - (0.07 + AnimTuning.FP_BODY_BACK)) < 0.001, "solve standing " + str(o))
	var deep: Vector3 = FpBody.solve_offset(Vector3(0, 1.1, 0), Vector3(0, 0.62, 0))
	check(absf(deep.y + AnimTuning.FP_MAX_SHIFT_Y) < 0.001, "drop is clamped")
	check(deep.z > AnimTuning.FP_BODY_BACK + 0.1, "left over drop pushes the body back")

	var p := fake_player()
	root.add_child(p)
	var fp := FpBody.new()
	root.add_child(fp)
	await process_frame
	fp.set_process(false)
	var body: Node3D = fp.get("body")
	var ac: AnimationTree = fp.get("controller")
	check(fp.is_in_group("fp_body"), "joins group fp_body")
	check(body != null and body.get_parent() == p, "body sits under the player")
	check(ac != null, "controller built")
	ac.set_process(false)
	ac.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var parts: Dictionary = body.get("parts")
	for b in ["Head", "Neck", "LeftHand", "RightLowerArm"]:
		check((parts[b] as MeshInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, b + " shadow only")
	check((parts["LeftFoot"] as MeshInstance3D).layers == 1 << 18, "first person body on layer 19")
	check((parts["LeftFoot"] as MeshInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "feet visible")

	# Standing still: the head bone eye point sits at the camera height, a little behind it.
	sim(fp, 90)
	var cam: Camera3D = p.get("camera")
	var head: Node3D = p.get("head")
	var eye: Vector3 = fp.call("eye_point")
	check(absf(eye.y - head.global_position.y) < 0.03, "eye height matches the camera (%.3f vs %.3f)" % [eye.y, head.global_position.y])
	check(eye.z > head.global_position.z, "body sits behind the camera")
	# Looking down shows the feet.
	head.rotation.x = deg_to_rad(-80)
	var foot: Vector3 = (parts["RightFoot"] as MeshInstance3D).global_position
	check(cam.is_position_in_frustum(foot), "feet in view looking down")
	var chest: Vector3 = (parts["Chest"] as MeshInstance3D).global_position
	check(not cam.is_position_behind(chest) or chest.distance_to(cam.global_position) > 0.1, "camera not inside the chest")
	head.rotation.x = 0.0

	# Walking bobs the camera in step with the clip.
	p.set("velocity", Vector3(4.6, 0, 0))
	var max_bob := [0.0]
	sim(fp, 120, func() -> void: max_bob[0] = maxf(max_bob[0], absf((fp.call("applied_bob") as Vector3).y)))
	check(str(ac.get("state")) == "walk", "walking state")
	check(max_bob[0] > 0.01, "walk bobs the camera, max %.4f" % max_bob[0])
	check(cam.position.is_equal_approx(fp.call("applied_bob")), "bob is added to the camera")

	# Crouch: body moves back rather than through the floor.
	p.set("crouched", true)
	p.set("velocity", Vector3.ZERO)
	head.position.y = 0.62
	sim(fp, 90)
	check(body.position.y >= -AnimTuning.FP_MAX_SHIFT_Y - 0.001, "crouch keeps the feet up, y %.3f" % body.position.y)
	check(body.position.z > AnimTuning.FP_BODY_BACK + 0.05, "crouch pushes the body back, z %.3f" % body.position.z)
	p.set("crouched", false)
	head.position.y = 1.6

	# Slide rolls the head.
	var slide := Node.new()
	slide.set_script(_script("extends Node\nvar sliding := true\n"))
	p.add_child(slide)
	p.set("velocity", Vector3(9, 0, 0))
	sim(fp, 60)
	check(str(ac.get("state")) == "slide", "slide state")
	check(absf(head.rotation.z - deg_to_rad(4.0)) < 0.01, "slide roll %.3f" % head.rotation.z)
	slide.set("sliding", false)

	# A hard landing dips the camera.
	p.set("grounded", false)
	p.set("velocity", Vector3(0, -12, 0))
	sim(fp, 20)
	p.set("grounded", true)
	p.set("velocity", Vector3.ZERO)
	var min_bob := [0.0]
	sim(fp, 30, func() -> void: min_bob[0] = minf(min_bob[0], (fp.call("applied_bob") as Vector3).y))
	check(min_bob[0] < -0.05, "landing dip %.3f" % min_bob[0])

	# With fx/camera_fov_kick style node under the camera, the vertical bob and dip go to it.
	var kick := Node.new()
	kick.set_script(_script("extends Node\nvar lands := 0\nvar kicks := 0\nfunc apply_land(s: float) -> void:\n\tlands += 1\nfunc set_state_kick(n: String, a: float) -> void:\n\tkicks += 1\n"))
	cam.add_child(kick)
	p.set("grounded", false)
	p.set("velocity", Vector3(0, -12, 0))
	sim(fp, 10)
	p.set("grounded", true)
	p.set("velocity", Vector3(9, 0, 0))
	sim(fp, 30)
	check(int(kick.get("lands")) == 1, "landing goes to the fov kick node")
	check(int(kick.get("kicks")) > 0, "sprint kick goes to the fov kick node")
	check(absf((fp.call("applied_bob") as Vector3).y) < 0.0001, "no own vertical bob with the fov kick node")

	# A player with attach_body(node, first_person) gets the body through it, under its BodyRoot.
	var p2 := Node3D.new()
	p2.set_script(_script("extends Node3D\nvar head := Node3D.new()\nvar camera := Camera3D.new()\nvar velocity := Vector3.ZERO\nvar body_root := Node3D.new()\nvar fp_flag := false\nfunc _init() -> void:\n\thead.position.y = 1.6\n\tadd_child(head)\n\thead.add_child(camera)\n\tbody_root.name = \"BodyRoot\"\n\tbody_root.position = Vector3(0, 0.05, 0)\n\tadd_child(body_root)\nfunc attach_body(n: Node3D, first_person: bool) -> void:\n\tfp_flag = first_person\n\tbody_root.add_child(n)\nfunc is_on_floor() -> bool:\n\treturn true\n"))
	root.add_child(p2)
	var fp2 := FpBody.new()
	fp2.set_process(false)
	root.add_child(fp2)
	fp2.call("attach", p2)
	var b2: Node3D = fp2.get("body")
	check(b2.get_parent() == p2.get("body_root") and bool(p2.get("fp_flag")), "attach_body used with first_person true")
	sim(fp2, 90)
	var e2: Vector3 = fp2.call("eye_point")
	check(absf(e2.y - (p2.get("head") as Node3D).global_position.y) < 0.03, "eye lines up under BodyRoot too (%.3f vs %.3f, body %s)" % [e2.y, (p2.get("head") as Node3D).global_position.y, str(b2.position)])
	fp2.queue_free()
	p2.queue_free()

	# Leaving removes what it added.
	root.remove_child(fp)
	check(cam.position.is_zero_approx(), "camera offset removed, got " + str(cam.position))
	check(absf(head.rotation.z) < 0.0001, "roll removed")
	fp.free()
	p.queue_free()
	await process_frame
	if failures == 0:
		print("PASS test_fp_body")
	quit(1 if failures > 0 else 0)
