extends SceneTree
## Headless self test for scripts/fx/nanobot_assembly.gd.
## Run: godot --headless --path godot -s res://tests/duet/test_nanobot_assembly.gd (exits 0 on pass).

const Nanobot = preload("res://scripts/fx/nanobot_assembly.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func _make_gun() -> Node3D:
	var gun := Node3D.new()
	gun.position = Vector3(3, 1, -2)
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.1, 0.12, 0.6)
	body.mesh = box
	gun.add_child(body)
	var grip := MeshInstance3D.new()
	var grip_mesh := BoxMesh.new()
	grip_mesh.size = Vector3(0.06, 0.15, 0.08)
	grip.mesh = grip_mesh
	grip.position = Vector3(0, -0.12, 0.15)
	gun.add_child(grip)
	return gun


func _run() -> void:
	await process_frame
	var gun := _make_gun()
	root.add_child(gun)
	var fx: Nanobot = Nanobot.new()
	fx.auto_tick = false
	fx.free_when_done = false
	fx.rng_seed = 7
	fx.particle_count = 200
	root.add_child(fx)
	check(fx.is_in_group("nanobot_fx"), "joins group nanobot_fx")
	var events: Array = []
	fx.assembly_started.connect(func(t: Node3D) -> void: events.append(["start", t]))
	fx.assembly_finished.connect(func(t: Node3D) -> void: events.append(["done", t]))
	check(not fx.play(null), "null target refused")
	check(fx.play(gun), "play starts")
	check(events.size() == 1 and events[0][0] == "start", "assembly_started")
	check(not gun.visible, "target hidden at the start")
	check(fx.multimesh_instance().multimesh.instance_count == 200, "particle count")
	var pts := fx.surface_points()
	var inside := true
	for p in pts:
		if absf(p.x) > 0.051 or p.y < -0.196 or p.y > 0.061 or absf(p.z) > 0.301:
			inside = false
	check(inside, "surface points lie on the meshes in target space")
	check(fx.global_position.is_equal_approx(gun.global_position), "effect follows the target")

	fx.tick(0.75)
	check(absf(fx.progress() - 0.5) < 0.001, "half way")
	check(fx.running, "still running")
	fx.tick(0.5)
	check(gun.visible, "mesh revealed in the last part")
	var body := gun.get_child(0) as MeshInstance3D
	check(body.transparency > 0.0 and body.transparency < 1.0, "mesh fading in, got %f" % body.transparency)
	fx.tick(1.0)
	check(not fx.running, "finished")
	check(events.size() == 2 and events[1][0] == "done" and events[1][1] == gun, "assembly_finished")
	check(gun.visible and body.transparency == 0.0, "mesh fully visible at the end")

	# Reverse.
	var gone: Array = []
	fx.disassembly_finished.connect(func(t: Node3D) -> void: gone.append(t))
	fx.play(gun, true)
	check(gun.visible, "disassemble starts visible")
	fx.tick(2.0)
	check(gone == [gun], "disassembly_finished")
	check(not gun.visible, "hidden after disassembly")

	# Static helper with an empty node (no meshes) still runs and frees itself.
	var empty := Node3D.new()
	root.add_child(empty)
	var helper := Nanobot.assemble(empty, 0.2)
	check(helper != null and helper.get_parent() == root, "helper added next to the target")
	check(Nanobot.assemble(null) == null, "helper with null returns null")
	var start := Time.get_ticks_msec()
	while is_instance_valid(helper) and Time.get_ticks_msec() - start < 3000:
		await process_frame
	check(not is_instance_valid(helper), "helper frees itself when done")
	check(empty.visible, "empty target visible after assembly")

	fx.queue_free()
	gun.queue_free()
	empty.queue_free()
	if failures == 0:
		print("TEST OK test_nanobot_assembly")
	quit(0 if failures == 0 else 1)
