extends SceneTree
## Headless self test for scripts/game/ping_system.gd.
## Run: godot --headless --path godot -s res://tests/duet/test_ping_system.gd (exits 0 on pass).

const PingSystem = preload("res://scripts/game/ping_system.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(10, 10, 1)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(0, 0, -20)
	root.add_child(wall)

	var player := CharacterBody3D.new()
	var pshape := CollisionShape3D.new()
	pshape.shape = CapsuleShape3D.new()
	player.add_child(pshape)
	player.add_to_group("player")
	player.set_meta("team", "red")
	root.add_child(player)
	var cam := Camera3D.new()
	player.add_child(cam)

	var mate := Node3D.new()
	mate.set_meta("team", "red")
	root.add_child(mate)
	var enemy := Node3D.new()
	enemy.add_to_group("team_blue")
	root.add_child(enemy)

	var ps: PingSystem = PingSystem.new()
	root.add_child(ps)
	await process_frame
	await physics_frame
	await physics_frame
	check(ps.is_in_group("ping_system"), "joins group ping_system")
	check(InputMap.has_action("ping"), "ping action registered")

	var added: Array = []
	ps.ping_added.connect(func(m: Node3D, _o: Node, t: String) -> void: added.append([m, t]))
	var removed: Array = []
	ps.ping_removed.connect(func(_m: Node3D, r: String) -> void: removed.append(r))

	# Raycast from the camera hits the wall front face at z -19.5, ignoring the player capsule.
	var m := ps.ping(player, cam)
	check(m != null, "camera ping hits the wall")
	if m:
		check(absf(m.global_position.z - (-19.5)) < 0.1, "marker on the wall face, z %.2f" % m.global_position.z)
		ps.tick(0.0001)
		var label: Label3D = m.get_node("Distance")
		check(label.text == "19 m", "distance label, got '%s'" % label.text)
		check(m.visible, "own team ping visible")
	check(added.size() == 1 and added[0][1] == "red", "ping_added with team")

	# Turn away: nothing to hit.
	cam.rotation.y = PI
	check(ps.ping(player, cam) == null, "no hit means no ping")
	cam.rotation.y = 0.0

	# Team-only visibility.
	var em := ps.ping_at(enemy, Vector3(3, 0, -5))
	var mm := ps.ping_at(mate, Vector3(-3, 0, -5))
	ps.tick(0.01)
	check(not em.visible, "enemy team ping hidden from the viewer")
	check(mm.visible, "teammate ping visible")
	check(ps.pings_for_team("blue").size() == 1, "pings_for_team")

	# Max 3 per owner, oldest replaced.
	var first := ps.active_pings()[0]
	ps.ping_at(player, Vector3(1, 0, -1))
	ps.ping_at(player, Vector3(2, 0, -1))
	check(ps.count_for(player) == 3, "three pings for the player")
	ps.ping_at(player, Vector3(3, 0, -1))
	check(ps.count_for(player) == 3, "still three after a fourth")
	check(not ps.active_pings().has(first), "oldest ping replaced")
	check(removed.has("replaced"), "ping_removed with reason replaced")

	# Expiry after 8 s.
	ps.tick(7.0)
	check(ps.active_pings().size() == 5, "nothing expires before 8 s")
	ps.tick(1.5)
	check(ps.active_pings().is_empty(), "all pings expire after 8 s")
	check(removed.count("expired") == 5, "expired reason reported, got %d" % removed.count("expired"))

	# Nameless owner and clear.
	ps.ping_at(null, Vector3.ZERO)
	check(ps.active_pings().size() == 1, "ping with no owner works")
	ps.clear()
	check(ps.active_pings().is_empty() and removed.has("cleared"), "clear removes everything")
	check(PingSystem.distance_text(12.6) == "13 m", "distance text rounds")
	await process_frame

	if failures == 0:
		print("TEST OK ping_system")
		quit(0)
	else:
		print("TEST FAIL ping_system: %d" % failures)
		quit(1)
