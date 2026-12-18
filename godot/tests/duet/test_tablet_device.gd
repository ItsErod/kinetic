extends SceneTree
## Headless self test for rerouted job c50: scripts/tablet/tablet_math.gd, tablet_device.gd, page_status.gd and
## shaders/tablet_screen.gdshader.
## Run: godot --headless --path godot -s res://tests/duet/test_tablet_device.gd (exits 0 on pass).

const TabletMath = preload("res://scripts/tablet/tablet_math.gd")
const TabletDevice = preload("res://scripts/tablet/tablet_device.gd")
const PageStatus = preload("res://scripts/tablet/page_status.gd")
const TabletTuning = preload("res://scripts/tablet/tablet_tuning.gd")

var failures := 0
var clicks := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func click(dev: Node, cam: Camera3D, at: Vector2) -> bool:
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = at
	var hit: bool = dev.call("forward_mouse", cam, down)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = at
	dev.call("forward_mouse", cam, up)
	return hit


func _run() -> void:
	await process_frame
	check(TabletMath.self_test(), "tablet_math self_test passes")
	check(TabletDevice.self_test(), "device self_test passes")
	print("TABLET SELF TEST " + ("OK" if TabletDevice.self_test() else "FAIL"))
	check(ResourceLoader.exists("res://shaders/tablet_screen.gdshader"), "screen shader exists")
	var sh: Shader = load("res://shaders/tablet_screen.gdshader")
	check(sh != null and sh.code.contains("filter_linear_mipmap"), "screen samples with linear mipmaps")

	var world := Node3D.new()
	root.add_child(world)
	var cam := Camera3D.new()
	cam.fov = 75.0
	world.add_child(cam)
	cam.current = true
	var dev: Node3D = TabletDevice.new()
	dev.set("model_path", "res://assets/models/tablet/definitely_missing.glb")
	world.add_child(dev)
	await process_frame
	var vp: SubViewport = dev.get("viewport")
	check(vp != null and vp.size == Vector2i(1280, 800), "viewport is 1280 x 800")
	check(vp.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "viewport updates always")
	var ui: Control = dev.get("ui_root")
	check(ui != null and ui.name == "UIRoot", "UIRoot exists")
	check(dev.call("uses_primitive"), "missing model falls back to the primitive frame")
	dev.call("set_model_path", "res://nothing/here.glb")
	await process_frame
	check(dev.call("uses_primitive"), "set_model_path with a missing file keeps the primitive")
	var scr: MeshInstance3D = dev.get("screen")
	check(scr != null and scr.material_override is ShaderMaterial, "screen uses the shader material")
	check((scr.mesh as QuadMesh).size.is_equal_approx(TabletTuning.SCREEN_M), "screen size")
	# QuadMesh UV convention: the +x +y corner is uv (1, 0).
	var arr: Array = scr.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var best := 0
	for i in verts.size():
		if verts[i].x + verts[i].y > verts[best].x + verts[best].y:
			best = i
	check(uvs[best].is_equal_approx(Vector2(1, 0)), "top right of the quad is uv (1, 0): " + str(uvs[best]))
	# Put the device 0.3 m in front of the camera, a little scaled, and click its middle.
	dev.position = Vector3(0, 0, -0.3)
	dev.scale = Vector3.ONE * 1.5
	await process_frame
	var btn := Button.new()
	btn.text = "TEST"
	btn.position = Vector2(540, 340)
	btn.size = Vector2(200, 120)
	btn.pressed.connect(func() -> void: clicks += 1)
	ui.add_child(btn)
	await process_frame
	var centre := cam.unproject_position(scr.global_position)
	check(click(dev, cam, centre), "click on the screen hits")
	var px: Vector2 = dev.call("get_cursor_pixel")
	check(px.distance_to(Vector2(640, 400)) < 3.0, "centre maps to pixel 640, 400: " + str(px))
	await process_frame
	check(clicks == 1, "the click reaches a button inside the viewport: " + str(clicks))
	var ring: Control = dev.get("cursor")
	check(ring.visible, "cursor ring shows at the hit")
	check(not click(dev, cam, Vector2(2, 2)), "a click outside the screen misses")
	check((dev.call("get_cursor_pixel") as Vector2) == Vector2(-1, -1), "cursor reset on a miss")
	# Screen size and shader controls.
	dev.call("set_screen_size", Vector2(0.3, 0.1875))
	await process_frame
	check((dev.call("screen_size_m") as Vector2).is_equal_approx(Vector2(0.3, 0.1875)), "set_screen_size")
	check(dev.call("uses_primitive"), "frame rebuilt at the new size")
	dev.call("set_flash", 0.5)
	dev.call("set_brightness", 0.2)
	dev.call("set_active", true)
	check(dev.call("is_active"), "set_active on")
	dev.call("set_active", false)
	# Status page in the device viewport.
	var player := CharacterBody3D.new()
	player.add_to_group("player")
	player.velocity = Vector3(3, 0, 4)
	world.add_child(player)
	var page: Control = PageStatus.new()
	dev.call("show_page", page)
	await process_frame
	await process_frame
	check(page.get("page_title") == "STATUS", "status page title")
	check(not page.call("handle_action", "accept"), "status page passes actions to the host")
	page.call("refresh")
	var sl: Label = page.get("speed_label")
	check(sl.text == "5.0 m/s", "status page shows speed: " + sl.text)
	check((page.get("ammo_label") as Label).text == "-", "no gun shows a dash")
	world.queue_free()
	await process_frame
	await process_frame
	if failures == 0:
		print("PASS test_tablet_device")
		quit(0)
	else:
		print("FAILED test_tablet_device: " + str(failures))
		quit(1)
