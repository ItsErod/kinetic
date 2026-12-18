extends SceneTree
## Headless self test for D37: scripts/game/tablet_arm.gd (wrist tablet arm, contract in docs/kb/briefs/tablet.md).
## Run: godot --headless --path godot -s res://tests/duet/test_tablet_arm.gd (exits 0 on pass).

const TabletArm = preload("res://scripts/game/tablet_arm.gd")
const AnimTuning = preload("res://scripts/game/anim_tuning.gd")

var failures := 0
var raised_count := 0
var lowered_count := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func layers_ok(n: Node, want: int) -> bool:
	for c in n.get_children():
		if c is VisualInstance3D and (c as VisualInstance3D).layers != want:
			return false
		if not layers_ok(c, want):
			return false
	return true


func socket_cam(arm: Node, cam: Camera3D) -> Transform3D:
	var s: Node3D = arm.call("get_wrist_socket")
	return cam.global_transform.affine_inverse() * s.global_transform


func settle(arm: Node, frames: int, dt: float = 1.0 / 60.0) -> void:
	for i in frames:
		arm.call("step", dt)
		await process_frame


func run_camera(pitch_deg: float, label: String) -> void:
	var cam := Camera3D.new()
	cam.fov = AnimTuning.TABLET_FRAME_FOV
	root.add_child(cam)
	cam.global_transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(pitch_deg), 0.7, 0)), Vector3(3, 1.6, -2))
	var arm: Node3D = TabletArm.new()
	arm.set("auto_attach", false)
	root.add_child(arm)
	arm.set_process(false)
	arm.call("attach_to_camera", cam)
	arm.call("set_sway", 0.0)
	arm.call("set_raise", 1.0)
	await settle(arm, 3)
	var s := socket_cam(arm, cam)
	var want := AnimTuning.TABLET_WRIST_RAISED_POS
	check(s.origin.distance_to(want) < 0.003, label + ": raised wrist device low and left, got " + str(s.origin))
	check(s.basis.z.normalized().dot(-want.normalized()) > 0.995, label + ": wrist screen faces the eye, z " + str(s.basis.z))
	check(s.basis.y.normalized().dot(Vector3.UP) > 0.8, label + ": wrist screen roughly upright")
	# The hologram settles centred on the camera axis, facing the camera, clear of the wrist device.
	var h_node: Node3D = arm.call("get_holo_socket")
	var h := cam.global_transform.affine_inverse() * h_node.global_transform
	check(h.origin.distance_to(Vector3(0, 0, -AnimTuning.TABLET_RAISED_DISTANCE)) < 0.003,
		label + ": hologram on the camera axis, got " + str(h.origin))
	check(h.basis.z.normalized().dot(Vector3.BACK) > 0.995 and h.basis.y.normalized().dot(Vector3.UP) > 0.995,
		label + ": hologram faces the camera upright")
	var hs: Vector2 = arm.call("holo_size", cam)
	check(s.origin.y < -hs.y * 0.5 * 0.6 or s.origin.x < -hs.x * 0.5 * 0.6,
		label + ": wrist device sits off the middle of the hologram, wrist " + str(s.origin) + " holo " + str(hs))
	# The arm reaches the socket: the elbow is a forearm segment away and sits low and left of the screen.
	var body: Node3D = arm.get("body")
	var sk: Skeleton3D = body.get("skeleton")
	var elbow := cam.global_transform.affine_inverse() * (sk.get_node("LeftLowerArmPart") as Node3D).global_position
	var wrist := cam.global_transform.affine_inverse() * (sk.get_node("LeftHandPart") as Node3D).global_position
	var ua := cam.global_transform.affine_inverse() * (sk.get_node("LeftUpperArmPart") as Node3D).global_position
	check(absf(elbow.distance_to(wrist) - 0.26) < 0.003, label + ": forearm length kept")
	check(absf(ua.distance_to(elbow) - AnimTuning.TABLET_UPPER_ARM) < 0.003, label + ": upper arm length kept")
	check(elbow.x < -0.05 and elbow.y < 0.0, label + ": elbow low and left, got " + str(elbow))
	check(wrist.x > s.origin.x, label + ": hand to the right of the wrist device, got " + str(wrist))
	check(ua.z > elbow.z, label + ": upper arm comes from behind the elbow")
	# Lowered: out of view below the camera and hidden.
	arm.call("set_raise", 0.0)
	await settle(arm, 2)
	var low := socket_cam(arm, cam)
	var below := low.origin.y < -0.3 or not (arm.get("rig") as Node3D).visible
	check(below, label + ": lowered socket at the hip, got " + str(low.origin))
	check(not (arm.get("rig") as Node3D).visible, label + ": arm hidden when lowered")
	arm.queue_free()
	cam.queue_free()
	await process_frame


func _run() -> void:
	await process_frame
	# Framing maths.
	var w := TabletArm.screen_width_for_fraction(0.78, 0.4, 75.0, 16.0 / 9.0)
	check(absf(TabletArm.screen_fill_fraction(w, 0.4, 75.0, 16.0 / 9.0) - 0.78) < 0.0001, "fill fraction round trip")
	check(w > 0.8 and w < 0.9, "screen width for 78 percent at 0.4 m, fov 75, 16:9 is about 0.85 m, got " + str(w))
	check(TabletArm.ease_cubic(0.0) == 0.0 and TabletArm.ease_cubic(1.0) == 1.0 and
		absf(TabletArm.ease_cubic(0.5) - 0.5) < 0.0001, "cubic ease ends")

	# Hologram size: 78 percent of the width at 16:9, capped by height on ultrawide, tablet aspect kept.
	var h169 := TabletArm.holo_size_for(75.0, 16.0 / 9.0)
	check(absf(TabletArm.screen_fill_fraction(h169.x, 0.4, 75.0, 16.0 / 9.0) - 0.78) < 0.001, "hologram 78 percent wide at 16:9")
	check(absf(h169.x / h169.y - AnimTuning.TABLET_HOLO_ASPECT) < 0.001, "hologram keeps the 1280 x 800 shape")
	var view_h := 2.0 * 0.4 * tan(deg_to_rad(75.0) * 0.5)
	var h43 := TabletArm.holo_size_for(75.0, 4.0 / 3.0)
	check(h43.y <= AnimTuning.TABLET_HOLO_MAX_HEIGHT * view_h + 0.0001, "4:3 hologram capped by height")
	var h329 := TabletArm.holo_size_for(75.0, 32.0 / 9.0)
	check(TabletArm.screen_fill_fraction(h329.x, 0.4, 75.0, 32.0 / 9.0) <= 0.781, "ultrawide hologram no wider than 78 percent")
	check(h329.y <= AnimTuning.TABLET_HOLO_MAX_HEIGHT * view_h + 0.0001, "ultrawide hologram fits the height")
	check(TabletArm.holo_size_for(100.0, 16.0 / 9.0).x > h169.x, "wider fov gives a bigger hologram")

	# Group, socket node and layer.
	var arm: Node3D = TabletArm.new()
	arm.set("auto_attach", false)
	root.add_child(arm)
	arm.set_process(false)
	check(get_first_node_in_group("tablet_arm") == arm, "in group tablet_arm")
	var sock: Node3D = arm.call("get_wrist_socket")
	check(sock is Marker3D and sock.name == "WristSocket", "socket is a Marker3D named WristSocket")
	for m in ["set_raise", "get_wrist_socket", "set_sway", "play_raise", "play_lower", "set_ready_room",
			"get_holo_socket", "holo_progress", "holo_size"]:
		check(arm.has_method(m), "has " + m)
	check(layers_ok(arm.get("body"), 1 << (AnimTuning.BODY_LAYER_FIRST_PERSON - 1)), "arm on layer 19")
	var body: Node3D = arm.get("body")
	var head_meshes: Array = body.call("bone_meshes", "Head")
	var head_hidden := true
	for mi in head_meshes:
		if (mi as Node3D).visible:
			head_hidden = false
	check(head_hidden, "everything but the left arm is hidden")
	var hsock: Node3D = arm.call("get_holo_socket")
	check(hsock is Marker3D and hsock.name == "HoloSocket", "hologram socket is a Marker3D named HoloSocket")
	arm.call("set_raise", 0.3)
	check(float(arm.call("holo_progress")) == 0.0, "hologram still folded early in the raise")
	check(hsock.transform.is_equal_approx(arm.call("socket_target")), "folded hologram sits on the wrist device")
	arm.call("set_raise", 0.7)
	var unfold_mid := float(arm.call("holo_progress"))
	check(unfold_mid > 0.0 and unfold_mid < 1.0, "hologram unfolds during the raise")
	arm.call("set_raise", 1.0)
	check(float(arm.call("holo_progress")) == 1.0, "hologram fully out when raised")
	arm.call("set_raise", 0.0)
	var arm_meshes: Array = body.call("bone_meshes", "LeftLowerArm")
	check(not arm_meshes.is_empty() and (arm_meshes[0] as Node3D).visible, "left forearm shows")
	arm.call("set_team", "blue")
	check(str(body.get("team")) == "blue", "team passes to the arm")
	arm.queue_free()
	await process_frame

	# Pose with a level camera, a ready room style 35 degree down pitch and a slight up pitch.
	await run_camera(0.0, "level")
	await run_camera(-35.0, "ready room pitch")
	await run_camera(10.0, "looking up")

	# Raise and lower timing and signals; viewmodel left arm hidden while up.
	var cam := Camera3D.new()
	root.add_child(cam)
	var segs := {}
	var holder := VmHolder.new()
	for k in ["l_upper", "l_fore", "l_hand", "r_upper", "r_fore", "r_hand"]:
		var mi := MeshInstance3D.new()
		holder.add_child(mi)
		segs[k] = mi
	holder.segments = segs
	holder.add_to_group("viewmodel_arms")
	root.add_child(holder)
	arm = TabletArm.new()
	arm.set("auto_attach", false)
	root.add_child(arm)
	arm.set_process(false)
	arm.call("attach_to_camera", cam)
	arm.connect("raise_finished", func() -> void: raised_count += 1)
	arm.connect("lower_finished", func() -> void: lowered_count += 1)
	arm.call("set_raise", 0.0)
	arm.call("play_raise")
	await settle(arm, 10)
	var mid := float(arm.get("raise"))
	check(mid > 0.05 and mid < 0.95, "raise in progress after 10 frames, got " + str(mid))
	check(not (segs["l_fore"] as Node3D).visible, "viewmodel left forearm hidden while up")
	check((segs["r_fore"] as Node3D).visible, "viewmodel right forearm stays")
	await settle(arm, 15)
	check(raised_count == 1 and bool(arm.call("is_raised")), "raise_finished after about 0.35 s")
	arm.call("play_lower")
	await settle(arm, 13)
	check(lowered_count == 0, "lower not finished after 13 frames")
	await settle(arm, 4)
	check(lowered_count == 1 and float(arm.get("raise")) == 0.0, "lower_finished after about 0.25 s")
	check((segs["l_fore"] as Node3D).visible, "viewmodel left forearm restored when lowered")

	# Sway: moves the socket a little at strength 1, not at all at 0; the ready room holds it up with more sway.
	arm.call("set_raise", 1.0)
	arm.call("set_sway", 0.0)
	await settle(arm, 2)
	var a := socket_cam(arm, cam).origin
	await settle(arm, 60)
	check(socket_cam(arm, cam).origin.distance_to(a) < 0.0001, "no sway at strength 0")
	arm.call("set_sway", 1.0)
	var spread := 0.0
	for i in 8:
		await settle(arm, 30)
		spread = maxf(spread, socket_cam(arm, cam).origin.distance_to(a))
	check(spread > 0.001 and spread < 0.012, "idle sway is small but present, got " + str(spread))
	arm.call("set_raise", 0.0)
	arm.call("set_ready_room", true)
	check(float(arm.get("raise")) == 1.0 and bool(arm.get("ready_room")), "ready room holds the arm up")

	print("test_tablet_arm: " + ("PASS" if failures == 0 else "FAIL (" + str(failures) + ")"))
	quit(0 if failures == 0 else 1)


class VmHolder:
	extends Node
	var segments: Dictionary = {}
