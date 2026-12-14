extends SceneTree
## Headless self test for scripts/hub/neon_signs.gd.
## Run: godot --headless --path godot -s res://tests/duet/test_neon_signs.gd (exits 0 on pass).

const NeonSigns = preload("res://scripts/hub/neon_signs.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var b: NeonSigns = NeonSigns.new()
	b.rng_seed = 3
	var built: Array = []
	b.sign_built.connect(func(s: Node3D) -> void: built.append(s))
	root.add_child(b)
	check(b.is_in_group("neon_sign_builder"), "joins group neon_sign_builder")
	check(b.signs().size() == 8, "default sets build eight signs, got %d" % b.signs().size())
	check(built.size() == 8, "sign_built per sign")
	var reds := b.signs_for_team("red")
	var blues := b.signs_for_team("blue")
	check(reds.size() == 4 and blues.size() == 4, "four per team")
	check(get_nodes_in_group("neon_signs").size() == 8, "signs join group neon_signs")
	for s in reds:
		check(s.position.x < 0.0, "red signs on the west side")
		var facing := s.global_transform.basis.z
		check(facing.x > 0.9, "red signs face east")
	for s in blues:
		check(s.position.x > 0.0, "blue signs on the east side")
		check(s.global_transform.basis.z.x < -0.9, "blue signs face west")
	var first := reds[0]
	var label := first.get_node("Text") as Label3D
	check(label != null and label.text == "RED SECTOR", "label text")
	check(label.modulate.r > 1.0, "text color is HDR so it glows")
	check(first.get_node_or_null("Spill") is OmniLight3D, "spill light")
	check(first.get_node("Tubes").get_child_count() == 4, "four tube segments")

	var custom := b.build_sign("KINETIC", NeonSigns.CYAN, Vector3(0, 6, -59), 0.0, 1.2, "nonsense")
	check(custom.get_meta("flicker") == "steady", "unknown flicker falls back to steady")
	check(b.signs().size() == 9, "custom sign added")

	b.set_flicker(custom, "broken")
	var saw_dark := false
	var saw_bright := false
	for i in 600:
		b.tick(1.0 / 60.0)
		var lvl := NeonSigns.level_of(custom)
		saw_dark = saw_dark or lvl < 0.2
		saw_bright = saw_bright or lvl > 0.9
	check(saw_dark and saw_bright, "broken flicker drops out and comes back")

	b.set_flicker(custom, "buzz")
	b.tick(0.1)
	check(NeonSigns.level_of(custom) >= 0.6 and NeonSigns.level_of(custom) <= 1.0, "buzz stays in range")
	b.set_sign_on(custom, false)
	b.tick(0.5)
	check(NeonSigns.level_of(custom) == 0.0, "off stays dark through ticks")
	check((custom.get_node("Spill") as OmniLight3D).light_energy == 0.0, "off light has no energy")
	b.set_sign_on(custom, true)
	check(NeonSigns.level_of(custom) == 1.0, "back on")

	var plain: NeonSigns = NeonSigns.new()
	plain.auto_build = false
	plain.with_lights = false
	root.add_child(plain)
	check(plain.signs().is_empty(), "auto_build off builds nothing")
	var s2 := plain.build_sign("X", NeonSigns.RED, Vector3.ZERO)
	check(s2.get_node_or_null("Spill") == null, "no light when with_lights is off")
	custom.queue_free()
	await process_frame
	check(b.signs().size() == 8, "freed signs drop out of the list")

	b.queue_free()
	plain.queue_free()
	if failures == 0:
		print("TEST OK test_neon_signs")
	quit(0 if failures == 0 else 1)
