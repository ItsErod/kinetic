extends SceneTree
## D35 test: soldier_team_fx.gd on soldiers from soldier_factory. Headless.

const Factory = preload("res://scripts/game/soldier_factory.gd")
const Fx = preload("res://scripts/game/soldier_team_fx.gd")
const AnimTuning = preload("res://scripts/game/soldier_team_fx.gd")


class Owner3D extends Node3D:
	signal damaged(amount: float)
	signal died
	signal respawned


class Events extends Node:
	signal died(runner: Node, killer: Node)


func _initialize() -> void:
	_run()


func _check(ok: bool, what: String) -> bool:
	if not ok:
		print("FAIL " + what)
	return ok


func _run() -> void:
	await process_frame
	var ok := true
	var ev := Events.new()
	ev.add_to_group("game_events")
	root.add_child(ev)
	var factory: Node = Factory.new()
	root.add_child(factory)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	var owners: Array[Owner3D] = []
	for i in 8:
		var o := Owner3D.new()
		o.position = Vector3(i * 2.0, 0, -3.0)
		root.add_child(o)
		var s: Node3D = factory.call("build_soldier", "red" if i % 2 == 0 else "blue")
		o.add_child(s)
		owners.append(o)
	await process_frame
	var s0: Node3D = owners[0].get_child(0)
	var fx: Node3D = s0.get_meta("team_fx")
	ok = _check(fx != null and fx.is_in_group("soldier_team_fx"), "factory adds the effect") and ok
	var visor: StandardMaterial3D = s0.call("material", "visor")
	var strip: StandardMaterial3D = s0.call("material", "strip")
	ok = _check(visor.emission.is_equal_approx(AnimTuning.FX_RED * 0.35), "red visor glow") and ok
	ok = _check(strip.next_pass is ShaderMaterial, "rim pass on strip") and ok
	# Team switch through the effect also switches the body.
	fx.call("set_team", "blue")
	ok = _check(str(s0.get("team")) == "blue" and fx.call("team_color") == AnimTuning.FX_BLUE, "set_team blue") and ok
	ok = _check((strip.next_pass as ShaderMaterial).get_shader_parameter("rim_color") == AnimTuning.FX_BLUE, "rim blue") and ok
	# Flash through the owner's damaged signal: starts white, ends at the team colour.
	owners[0].damaged.emit(25.0)
	ok = _check(fx.call("is_flashing") and visor.emission.is_equal_approx(Color.WHITE), "flash white") and ok
	fx.call("step", AnimTuning.FX_FLASH_TIME + 0.01)
	ok = _check(not fx.call("is_flashing") and visor.emission.is_equal_approx(AnimTuning.FX_BLUE * 0.35), "flash back to team") and ok
	# Light budget: six of eight lit.
	var lit: int = fx.call("update_lights", cam.global_position)
	ok = _check(lit == AnimTuning.FX_LIGHT_MAX, "six lights (got %d)" % lit) and ok
	var far: Node3D = owners[7].get_child(0).get_meta("team_fx")
	ok = _check(not (far.get("light") as OmniLight3D).visible, "farthest unlit") and ok
	var order: Array[int] = Fx.pick_nearest([Vector3(9, 0, 0), Vector3(1, 0, 0), Vector3(4, 0, 0)] as Array[Vector3], Vector3.ZERO, 2)
	ok = _check(order == [1, 2], "pick_nearest") and ok
	# Death through game_events died(runner, killer): grey glow, then a full fade, then respawn restores.
	var faded := [false]
	fx.connect("faded", func() -> void: faded[0] = true)
	ev.died.emit(owners[0], owners[1])
	ok = _check(fx.get("dead") == true, "dead from game_events") and ok
	fx.call("step", AnimTuning.FX_DEAD_DIM)
	ok = _check(visor.emission.is_equal_approx(AnimTuning.FX_DEAD_COLOR), "grey when dead") and ok
	ok = _check(strip.next_pass == null, "rim off when dead") and ok
	fx.call("flash_hit", 1.0)
	ok = _check(not fx.call("is_flashing"), "no flash when dead") and ok
	lit = fx.call("update_lights", cam.global_position)
	ok = _check(not (fx.get("light") as OmniLight3D).visible, "dead soldier unlit") and ok
	fx.call("step", AnimTuning.FX_FADE_DELAY + AnimTuning.FX_FADE_TIME)
	var mesh := s0.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	ok = _check(faded[0] and is_equal_approx(mesh.transparency, 1.0), "faded out") and ok
	owners[0].respawned.emit()
	ok = _check(fx.get("dead") == false and is_equal_approx(mesh.transparency, 0.0), "respawn restores") and ok
	ok = _check(visor.emission.is_equal_approx(AnimTuning.FX_BLUE * 0.35), "glow back after respawn") and ok
	# Owner died signal also works, and a soldier with no owner signals is fine.
	var fx1: Node3D = owners[1].get_child(0).get_meta("team_fx")
	owners[1].died.emit()
	ok = _check(fx1.get("dead") == true, "owner died signal") and ok
	var lone: Node3D = factory.call("build_soldier", "")
	root.add_child(lone)
	await process_frame
	(lone.get_meta("team_fx") as Node).call("flash_hit", 2.0)
	(lone.get_meta("team_fx") as Node).call("step", 0.5)
	# soldier_shading rewriting the strip is noticed and the rim comes back.
	var shading: Node = load("res://scripts/game/soldier_shading.gd").new()
	root.add_child(shading)
	shading.call("refresh")
	fx.call("step", AnimTuning.FX_RECHECK)
	ok = _check(strip.next_pass is ShaderMaterial and strip.albedo_color.is_equal_approx(load("res://scripts/game/duet_materials.gd").band_color("blue")), "rim kept after shading, albedo untouched") and ok
	for _i in 3:
		await process_frame
	print("PASS test_soldier_team_fx" if ok else "FAIL test_soldier_team_fx")
	quit(0 if ok else 1)
