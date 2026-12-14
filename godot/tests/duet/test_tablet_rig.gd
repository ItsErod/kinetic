extends SceneTree
## Headless self test for rerouted job c52: scripts/tablet/tablet_rig.gd and shaders/tablet_bg_blur.gdshader.
## Run: godot --headless --path godot -s res://tests/duet/test_tablet_rig.gd (exits 0 on pass).

const TabletRig = preload("res://scripts/tablet/tablet_rig.gd")
const TabletTuning = preload("res://scripts/tablet/tablet_tuning.gd")

var failures := 0
var raised := 0
var lowered := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func steps(rig: Node, n: int, dt: float = 0.02) -> void:
	for i in n:
		var a: Variant = rig.call("arm")
		if rig.call("uses_duet_arm") and a is Node and (a as Node).has_method("step"):
			(a as Node).call("step", dt)
		rig.call("step", dt)


func run_case(spawn: bool) -> void:
	var tag := "duet arm" if spawn else "placeholder"
	var world := Node3D.new()
	root.add_child(world)
	var cam := Camera3D.new()
	cam.fov = 75.0
	world.add_child(cam)
	cam.current = true
	var rig: Node3D = TabletRig.new()
	rig.set("spawn_arm", spawn)
	world.add_child(rig)
	rig.set_process(false)
	rig.connect("raise_finished", func() -> void: raised += 1)
	rig.connect("lower_finished", func() -> void: lowered += 1)
	raised = 0
	lowered = 0
	await process_frame
	rig.call("attach_to_camera", cam)
	var a: Variant = rig.call("arm")
	if a is Node:
		(a as Node).set_process(false)
	check(rig.call("uses_duet_arm") == spawn, tag + ": arm kind")
	check(rig.is_in_group("tablet_rig"), tag + ": group")
	check(not rig.call("blur_active"), tag + ": no blur while lowered")
	var dev: Node3D = rig.get("device")
	check(not dev.visible, tag + ": tablet hidden while lowered")
	rig.call("raise")
	steps(rig, 30)
	check(rig.call("is_raised"), tag + ": raised")
	check(raised == 1, tag + ": raise_finished once: " + str(raised))
	var dip: Vector3 = rig.call("dip_amounts")
	check(is_equal_approx(dip.x, -TabletTuning.DIP_PITCH_DEG), tag + ": camera pitch dips 6 degrees")
	check(is_equal_approx(cam.position.y, -TabletTuning.DIP_DROP_M), tag + ": camera drops 2 cm")
	check(is_equal_approx(cam.fov, 75.0 - TabletTuning.FOV_PULL_DEG), tag + ": small fov pull")
	check(rig.call("blur_active"), tag + ": blur while raised")
	check(dev.visible and dev.get_parent() == rig.call("holo_socket"), tag + ": tablet at the holo socket")
	check(dev.has_method("set_frame_visible") and not dev.get("frame_visible"), tag + ": frame hidden for the hologram")
	var r: Vector4 = rig.call("screen_rect_uv")
	var frac := r.z - r.x
	check(frac >= 0.75 and frac <= 0.8, tag + ": screen fills 75 to 80 percent of the width: " + str(snappedf(frac, 0.001)))
	check(r.y > 0.0 and r.w < 1.0, tag + ": screen fits the height")
	rig.call("lower")
	steps(rig, 30)
	check(not rig.call("is_raised") and lowered == 1, tag + ": lowered once")
	check(is_zero_approx(cam.rotation.x) and is_zero_approx(cam.position.y), tag + ": dip undone")
	check(is_equal_approx(cam.fov, 75.0), tag + ": fov restored")
	await process_frame
	check(not rig.call("blur_active"), tag + ": blur removed")
	# Ready room: held up, lower does nothing.
	rig.set("ready_room_mode", true)
	steps(rig, 2)
	check(rig.call("is_raised"), tag + ": ready room holds it up")
	rig.call("lower")
	steps(rig, 30)
	check(rig.call("is_raised"), tag + ": lower ignored in the ready room")
	rig.call("force_lower")
	steps(rig, 30)
	check(not rig.call("is_raised"), tag + ": force_lower leaves the ready room")
	rig.call("set_raised_instant", true)
	steps(rig, 1)
	rig.queue_free()
	await process_frame
	check(is_equal_approx(cam.fov, 75.0) and is_zero_approx(cam.position.y), tag + ": freeing restores the camera")
	world.queue_free()
	await process_frame
	await process_frame


func _run() -> void:
	await process_frame
	check(TabletRig.self_test(), "rig self_test passes")
	print("TABLET RIG SELF TEST " + ("OK" if TabletRig.self_test() else "FAIL"))
	var sh: Shader = load("res://shaders/tablet_bg_blur.gdshader")
	check(sh != null and sh.code.contains("hint_screen_texture"), "blur shader reads the screen texture")
	await run_case(false)
	await run_case(true)
	if failures == 0:
		print("PASS test_tablet_rig")
		quit(0)
	else:
		print("FAILED test_tablet_rig: " + str(failures))
		quit(1)
