extends SceneTree
## Headless self test for rerouted job c53: scripts/flow/ready_room.gd over real frames (fade in, tablet framing,
## mouse on the tablet). Run: godot --headless --path godot -s res://tests/duet/test_ready_room.gd (exits 0 on pass).

const ReadyRoom = preload("res://scripts/flow/ready_room.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var rr: Node3D = ReadyRoom.new()
	root.add_child(rr)
	await process_frame
	check(rr.call("fade_alpha") > 0.8, "starts black")
	await create_timer(0.7).timeout
	check(rr.call("fade_alpha") < 0.01, "faded in after 0.5 s: " + str(rr.call("fade_alpha")))
	var cam: Camera3D = rr.get("camera")
	var rig: Node = rr.get("rig")
	var r: Vector4 = rig.call("screen_rect_uv")
	check(r.z - r.x >= 0.75 and r.z - r.x <= 0.8, "tablet fills 75 to 80 percent: " + str(snappedf(r.z - r.x, 0.001)))
	check(get_nodes_in_group("player").is_empty(), "no hub player in the ready room")
	var wr := rr.find_child("WindowGlass", true, false)
	check(wr != null, "rain window")
	check(rr.find_child("StripWest", true, false) != null and rr.find_child("StripEast", true, false) != null, "red and blue strips")
	var lw := rr.find_child("LightWest", true, false) as OmniLight3D
	check(lw != null and lw.light_color.r > lw.light_color.b, "west light is red")
	check(rr.find_child("Rack", true, false).get_child_count() >= 2, "rack holds weapons")
	# A click in the middle of the window lands on the tablet.
	var vs := cam.get_viewport().get_visible_rect().size
	var ev := InputEventMouseMotion.new()
	ev.position = vs * 0.5
	var dev: Node = rig.get("device")
	check(dev.call("forward_mouse", cam, ev), "the screen centre is on the tablet")
	var px: Vector2 = dev.call("get_cursor_pixel")
	check(px.distance_to(Vector2(640, 400)) < 40.0, "centre maps near the middle of the page: " + str(px))
	rr.queue_free()
	await process_frame
	await process_frame
	if failures == 0:
		print("PASS test_ready_room")
		quit(0)
	else:
		print("FAILED test_ready_room: " + str(failures))
		quit(1)
