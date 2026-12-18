extends SceneTree
## Headless self test for scripts/tablet/page_map.gd.
## Run: godot --headless --path godot -s res://tests/duet/test_page_map.gd (exits 0 on pass).

const PageMap = preload("res://scripts/tablet/page_map.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var page: PageMap = PageMap.new()
	root.add_child(page)
	check(page.is_in_group("tablet_pages"), "joins group tablet_pages")
	var mr: Rect2 = page.map_rect()
	var c := mr.get_center()
	check(page.world_to_map(Vector3.ZERO).is_equal_approx(c), "origin maps to the center")
	check(page.world_to_map(Vector3(-60, 0, -60)).is_equal_approx(mr.position), "north west corner")
	check(page.world_to_map(Vector3(60, 5, 60)).is_equal_approx(mr.end), "south east corner, height ignored")
	check(page.world_to_map(Vector3(0, 0, -30)).y < c.y, "north is up")
	check(page.world_to_map(Vector3(30, 0, 0)).x > c.x, "east is right")

	# Draws with nothing in the world.
	page.queue_redraw()
	await process_frame

	var player := Node3D.new()
	player.add_to_group("player")
	player.set_meta("team", "blue")
	root.add_child(player)
	player.global_position = Vector3(20, 0, 10)
	check(absf(PageMap.heading_of(player)) < 0.001, "facing -Z is heading 0")
	player.rotation.y = -PI / 2.0
	check(absf(PageMap.heading_of(player) - PI / 2.0) < 0.001, "turned to face +X is heading 90 degrees")

	check(page.handle_action("up"), "zoom in handled")
	check(page.zoom() == 2.0, "zoom x2")
	check(page.world_to_map(Vector3(20, 0, 10)).is_equal_approx(c), "follow centers the player when zoomed")
	page.handle_action("left")
	check(not page.follow_player, "follow toggled off")
	check(page.world_to_map(Vector3.ZERO).is_equal_approx(c), "fixed view centers the hub")
	page.handle_action("up")
	page.handle_action("up")
	check(page.zoom() == 4.0, "zoom clamps at x4")
	page.handle_action("down")
	page.handle_action("down")
	page.handle_action("down")
	check(page.zoom() == 1.0, "zoom clamps at x1")
	check(not page.handle_action("jump"), "unknown action")

	var obj := Node3D.new()
	obj.add_to_group("objectives")
	obj.set_meta("team", "red")
	obj.set_meta("map_label", "A")
	root.add_child(obj)
	var mk := Node3D.new()
	mk.add_to_group("map_markers")
	mk.add_to_group("objectives")
	mk.set_meta("map_color", Color.GREEN)
	root.add_child(mk)
	var markers := page.objective_markers()
	check(markers.size() == 2, "a node in both groups counts once")
	check(markers[0][1] == PageMap.RED and markers[0][2] == "A", "team color and label")
	check(markers[1][1] == Color.GREEN, "map_color wins")

	var spawn := Node3D.new()
	spawn.add_to_group("spawn_red")
	root.add_child(spawn)
	var bot := Node3D.new()
	bot.add_to_group("range_bots")
	bot.set_meta("dead", true)
	root.add_child(bot)
	var geo := StaticBody3D.new()
	geo.add_to_group("map_geometry")
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4, 2, 8)
	cs.shape = box
	geo.add_child(cs)
	root.add_child(geo)
	page.queue_redraw()
	await process_frame
	await process_frame

	page.queue_free()
	for n in [player, obj, mk, spawn, bot, geo]:
		n.queue_free()
	# Tablet page contract: fills the 1280 x 800 viewport, the map square and legend fit, back goes to the host,
	# the wheel zooms and a click toggles follow.
	var holder := Control.new()
	holder.size = Vector2(1280, 800)
	root.add_child(holder)
	var big: PageMap = PageMap.new()
	holder.add_child(big)
	await process_frame
	await process_frame
	check(big.fills_viewport, "fills_viewport is true")
	check(big.size.is_equal_approx(Vector2(1280, 800)), "page fills the tablet viewport, got " + str(big.size))
	var bmr: Rect2 = big.map_rect()
	check(bmr.size.x >= 600.0 and bmr.end.y <= 800.0 and bmr.end.x < 1280.0 - 200.0,
		"map square is big and leaves room for the legend, got " + str(bmr))
	check(not big.handle_action("back"), "back is left to the host")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	var z0: int = big.zoom_index
	big._gui_input(wheel)
	check(big.zoom_index == mini(z0 + 1, PageMap.ZOOMS.size() - 1), "wheel up zooms in")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	var f0: bool = big.follow_player
	big._gui_input(click)
	check(big.follow_player != f0, "a click toggles follow")
	big.queue_redraw()
	await process_frame
	holder.queue_free()

	if failures == 0:
		print("TEST OK test_page_map")
	quit(0 if failures == 0 else 1)
