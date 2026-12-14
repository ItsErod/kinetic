extends SceneTree
## Headless self test for scripts/game/viewmodel_arms.gd.
## Run: godot --headless --path godot -s res://tests/duet/test_viewmodel_arms.gd (exits 0 on pass).

const VM = preload("res://scripts/game/viewmodel_arms.gd")
const AnimTuning = preload("res://scripts/game/anim_tuning.gd")

const DT := 1.0 / 120.0

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func run_for(va: Node, seconds: float, inputs: Dictionary) -> void:
	var n := int(seconds / DT)
	for i in n:
		va.call("step", DT, inputs)


func hand_error(va: Node, side: String, marker: Vector3) -> float:
	var rig: Node3D = va.get("rig")
	var hand: MeshInstance3D = (va.get("segments") as Dictionary)[side + "_hand"]
	return hand.position.distance_to(rig.transform * marker)


func _run() -> void:
	await process_frame
	# Two-bone solve keeps bone lengths.
	var r: Array = VM.solve_two_bone(Vector3.ZERO, Vector3(0.3, -0.2, -0.4), Vector3.DOWN, 0.36, 0.34)
	var elbow: Vector3 = r[0]
	var hand: Vector3 = r[1]
	check(absf(elbow.length() - 0.36) < 0.001, "upper arm length")
	check(absf(elbow.distance_to(hand) - 0.34) < 0.001, "forearm length")
	check(hand.distance_to(Vector3(0.3, -0.2, -0.4)) < 0.001, "hand reaches the target")

	var holder := Node3D.new()
	var cam := Camera3D.new()
	cam.fov = 90.0
	cam.add_to_group("player_camera")
	holder.add_child(cam)
	root.add_child(holder)
	var gun := Node.new()
	gun.set_script(_script("extends Node\nvar ammo := 30\nvar reloading := false\nvar viewmodel := Node3D.new()\nfunc _init() -> void:\n\tadd_to_group(\"gun\")\n"))
	root.add_child(gun)
	var va = VM.new()
	va.read_input = false
	var fired := [0]
	var events: Array = []
	va.fired.connect(func() -> void: fired[0] += 1)
	va.mag_out.connect(func() -> void: events.append("out"))
	va.mag_in.connect(func() -> void: events.append("in"))
	va.reload_finished.connect(func() -> void: events.append("done"))
	root.add_child(va)
	await process_frame
	va.set_process(false)
	check(va.is_in_group("viewmodel_arms"), "joins group viewmodel_arms")
	var rig: Node3D = va.rig
	check(rig.get_parent() == cam and va.arms.get_parent() == cam, "rig and arms under the camera")
	va.call("_poll_gun")
	check(not (gun.get("viewmodel") as Node3D).visible, "gun box viewmodel hidden")

	# Equip raises the carbine.
	va.equip()
	check(va.equip_t < 0.1, "equip starts low")
	var low := rig.position.y
	run_for(va, 0.6, {})
	check(va.equip_t >= 1.0 and rig.position.y > low + 0.15, "equip finishes raised")
	var markers: Dictionary = va.markers
	check(hand_error(va, "r", markers["grip"]) < 0.005, "right hand on the grip")
	check(hand_error(va, "l", markers["handguard"]) < 0.005, "left hand on the handguard")

	# Slide cant: rolled, support hand still on the handguard.
	run_for(va, 0.3, {"sliding": true})
	var roll := rad_to_deg(rig.transform.basis.get_euler().z)
	check(roll < -15.0, "slide cants the carbine, roll %.1f" % roll)
	check(hand_error(va, "l", markers["handguard"]) < 0.005, "support hand stays on the handguard in a slide")
	run_for(va, 0.3, {})

	# Sprint pose: muzzle down, hands on.
	run_for(va, 0.4, {"sprint": true, "speed": 9.0})
	check(va.sprint > 0.99 and rad_to_deg(rig.transform.basis.get_euler().x) < -15.0, "sprint lowers the muzzle")
	check(hand_error(va, "l", markers["handguard"]) < 0.005, "support hand on in sprint")
	run_for(va, 0.4, {})

	# ADS: sight lines up with the eye, fov zooms, ADS cancels sprint.
	var fov_before := cam.fov
	run_for(va, 0.3, {"ads": true, "sprint": true})
	var sight: Vector3 = rig.transform * (markers["sight"] as Vector3)
	check(sight.distance_to(Vector3(0, 0, -AnimTuning.VM_ADS_EYE_DIST)) < 0.01, "sight on the eye line " + str(sight))
	check(absf(cam.fov - (fov_before + AnimTuning.VM_ADS_FOV)) < 0.01, "ADS zoom")
	check(va.sprint < 0.01, "ADS wins over sprint")
	run_for(va, 0.3, {})
	check(absf(cam.fov - fov_before) < 0.01, "zoom returns")

	# Recoil: snaps back and settles inside a few shots.
	var rest_z := rig.position.z
	gun.set("ammo", 29)
	va.call("_poll_gun")
	check(fired[0] == 1, "a shot from the gun fires the arms")
	var peak := 0.0
	var peak_pitch := 0.0
	for i in 12:
		va.call("step", DT, {})
		peak = maxf(peak, rig.position.z - rest_z)
		peak_pitch = maxf(peak_pitch, rad_to_deg(rig.transform.basis.get_euler().x))
	check(peak > 0.01, "kick pushes back, peak %.4f" % peak)
	check(peak_pitch > 1.0, "kick pitches up, peak %.2f" % peak_pitch)
	check(va.muzzle_light.light_energy == 0.0, "flash is short")
	run_for(va, 0.25, {})
	check(absf(rig.position.z - rest_z) < 0.003, "recoil settles fast")

	# Inspect turns the carbine and firing cancels it.
	va.inspect()
	run_for(va, AnimTuning.VM_INSPECT_TIME * 0.5, {})
	check(rad_to_deg(rig.transform.basis.get_euler().y) > 30.0, "inspect turns the carbine")
	va.fire()
	check(va.inspect_t < 0.0, "fire cancels inspect")
	run_for(va, 0.5, {})

	# Reload from the gun: mag out, hand follows it, holds until the gun finishes, mag in.
	gun.set("reloading", true)
	va.call("_poll_gun")
	check(va.is_reloading(), "reload starts from the gun")
	run_for(va, va.reload_time * 0.3, {})
	var mag: Node3D = va.mag
	check(mag.position.y < -0.15, "mag pulled down, y %.3f" % mag.position.y)
	check(hand_error(va, "l", mag.position + Vector3(0, -0.06, 0)) < 0.01, "left hand holds the mag")
	run_for(va, va.reload_time * 0.9, {"ads": true})
	check(va.is_reloading() and va.reload_t <= 0.951, "holds near the end while the gun reloads")
	check(va.ads < 0.01, "no ADS while reloading")
	check(events.has("out") and events.has("in"), "mag out and in events " + str(events))
	gun.set("reloading", false)
	va.call("_poll_gun")
	run_for(va, 0.4, {})
	check(not va.is_reloading() and events.has("done"), "reload finishes")
	check(hand_error(va, "l", markers["handguard"]) < 0.005, "hand back on the handguard")
	check(absf(mag.position.y + 0.1) < 0.001 and mag.visible, "mag seated")

	# Empty reload adds the bolt release.
	var bolt := [0]
	va.bolt_released.connect(func() -> void: bolt[0] += 1)
	gun.set("ammo", 0)
	va.call("_poll_gun")
	gun.set("reloading", true)
	va.call("_poll_gun")
	check(va.reload_empty, "empty mag gives an empty reload")
	run_for(va, va.reload_time * 0.99, {})
	check(bolt[0] == 1, "bolt release on an empty reload")
	gun.set("reloading", false)
	gun.set("ammo", 30)
	va.call("_poll_gun")
	run_for(va, 0.3, {})
	check(not va.is_reloading(), "empty reload finishes")

	# Team strips.
	va.set_team("blue")
	# Leaving restores the gun viewmodel and the camera.
	root.remove_child(va)
	check((gun.get("viewmodel") as Node3D).visible, "gun viewmodel restored")
	check(rig.get_parent() == null, "rig removed from the camera")
	va.free()
	(gun.get("viewmodel") as Node3D).free()
	gun.queue_free()
	await process_frame

	# Gun with the chunk c22 hooks: WeaponSocket, set_procedural_visible, aim_amount, inspecting.
	var gun2 := Node.new()
	gun2.set_script(_script("extends Node\nvar ammo := 30\nvar reloading := false\nvar aim_amount := 0.0\nvar inspecting := false\nvar procedural := true\nvar viewmodel := Node3D.new()\nvar socket := Node3D.new()\nfunc _init() -> void:\n\tadd_to_group(\"gun\")\n\tsocket.name = \"WeaponSocket\"\n\tsocket.position = Vector3(0.2, -0.22, -0.32)\n\tviewmodel.add_child(socket)\nfunc _ready() -> void:\n\tget_tree().get_first_node_in_group(\"player_camera\").add_child(viewmodel)\nfunc set_procedural_visible(on: bool) -> void:\n\tprocedural = on\n"))
	root.add_child(gun2)
	var vb = VM.new()
	vb.read_input = false
	root.add_child(vb)
	await process_frame
	vb.set_process(false)
	vb.call("_poll_gun")
	var sock: Node3D = gun2.get("socket")
	check(vb.rig.get_parent() == sock, "carbine rides on the WeaponSocket")
	check(not bool(gun2.get("procedural")), "procedural carbine hidden through the gun")
	check((gun2.get("viewmodel") as Node3D).visible, "gun viewmodel itself stays visible")
	var fov0 := cam.fov
	gun2.set("aim_amount", 1.0)
	run_for(vb, 0.6, vb.call("gather_inputs"))
	var grip_cam: Vector3 = (vb.call("rig_in_camera") as Transform3D) * (vb.markers["grip"] as Vector3)
	check(grip_cam.distance_to(sock.position) < 0.01, "grip sits on the socket " + str(grip_cam))
	check(vb.ads > 0.99 and absf(cam.fov - fov0) < 0.001, "aim comes from the gun, no extra zoom")
	check(hand_error_cam(vb, "l", vb.markers["handguard"]) < 0.005, "support hand on the handguard on the socket")
	gun2.set("aim_amount", 0.0)
	gun2.set("inspecting", true)
	vb.call("step", DT, vb.call("gather_inputs"))
	check(vb.inspect_t >= 0.0, "inspect from the gun")
	root.remove_child(vb)
	check(bool(gun2.get("procedural")), "procedural carbine restored")
	vb.free()
	gun2.queue_free()
	holder.queue_free()
	await process_frame
	if failures == 0:
		print("PASS test_viewmodel_arms")
	quit(1 if failures > 0 else 0)


func hand_error_cam(va: Node, side: String, marker: Vector3) -> float:
	var hand: MeshInstance3D = (va.get("segments") as Dictionary)[side + "_hand"]
	return hand.position.distance_to((va.call("rig_in_camera") as Transform3D) * marker)


func _script(src: String) -> GDScript:
	var g := GDScript.new()
	g.source_code = src
	g.reload()
	return g
