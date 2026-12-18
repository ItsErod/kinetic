extends SceneTree
## Headless self test for scripts/fx/team_light_rig.gd.
## Run: godot --headless --path godot -s res://tests/duet/test_team_light_rig.gd (exits 0 on pass).

const TeamLightRig = preload("res://scripts/fx/team_light_rig.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	var tm := _FakeTeams.new()
	tm.add_to_group("team_manager")
	root.add_child(tm)
	var hero := _Fighter.new()
	hero.set_meta("team", "blue")
	root.add_child(hero)
	await process_frame

	var rig: TeamLightRig = TeamLightRig.attach(hero)
	rig.rng_seed = 99
	await process_frame
	check(rig.is_in_group("team_light_rigs"), "joins group team_light_rigs")
	check(rig.get_parent() == hero, "attached as a child")
	check(rig.rim is SpotLight3D and rig.fill is OmniLight3D, "rim spot and fill omni built")
	check(rig.team == "blue", "team read from character meta")
	check(rig.rim.light_color == Color("#2a7bff"), "rim is blue")
	check(rig.fill.light_color != rig.rim.light_color, "fill is a softer tint")
	check(is_equal_approx(rig.rim_energy(), 2.5) and is_equal_approx(rig.fill_energy(), 0.5), "normal preset energies")
	var to_char := (Vector3(0, rig.aim_height, 0) - rig.rim.position).normalized()
	check((-rig.rim.basis.z).dot(to_char) > 0.99, "rim aims at the chest")

	check(rig.set_preset("hero") and is_equal_approx(rig.rim_energy(), 4.5), "hero preset")
	check(not rig.set_preset("disco"), "unknown preset refused")
	check(rig.preset == "hero", "preset unchanged after a refusal")
	rig.set_preset("off")
	check(not rig.rim.visible and not rig.fill.visible, "off preset hides lights")
	rig.set_preset("normal")
	check(rig.rim.visible, "lights back on")

	# Flicker on damage.
	var done := [0]
	rig.flicker_finished.connect(func() -> void: done[0] += 1)
	hero.damaged.emit(hero, 50.0, Vector3.ZERO, false, 50.0)
	check(rig.flickering, "damage starts a flicker")
	var lowest := 99.0
	for i in 10:
		rig.tick(0.02)
		lowest = minf(lowest, rig.rim_energy())
	check(lowest < 2.5, "energy dips during flicker, lowest %.2f" % lowest)
	check(lowest >= 2.5 * (1.0 - rig.flicker_depth) - 0.001, "dip stays within flicker_depth")
	rig.tick(1.0)
	check(not rig.flickering and done[0] == 1, "flicker ends")
	check(is_equal_approx(rig.rim_energy(), 2.5), "energy restored after flicker")

	# Team switch through the team manager signal.
	tm.team_changed.emit(hero, "blue", "red")
	check(rig.team == "red" and rig.rim.light_color == Color("#ff2a3a"), "follows team_changed")
	var stranger := Node3D.new()
	tm.team_changed.emit(stranger, "red", "blue")
	check(rig.team == "red", "ignores other members")
	stranger.free()

	# Explicit team and a character with no signals.
	var plain := Node3D.new()
	root.add_child(plain)
	var r2: TeamLightRig = TeamLightRig.attach(plain, "red", "subtle")
	await process_frame
	check(r2.team == "red" and is_equal_approx(r2.rim_energy(), 1.2), "explicit team and preset")
	var r3: TeamLightRig = TeamLightRig.attach(Node3D.new(), "", "normal")
	check(TeamLightRig.color_for("") == TeamLightRig.COLOR_NEUTRAL, "neutral color without a team")
	r3.get_parent().free()

	if failures == 0:
		print("TEST OK team_light_rig")
		quit(0)
	else:
		print("TEST FAIL team_light_rig: %d" % failures)
		quit(1)


class _FakeTeams:
	extends Node
	signal team_changed(member: Node, old_team: String, new_team: String)


class _Fighter:
	extends Node3D
	signal damaged(bot: Node3D, amount: float, hit_pos: Vector3, headshot: bool, health_left: float)
