extends SceneTree
## D32: scripts/game/body_assembly.gd. Materials swap in and come back exactly, disassemble hides, swap_loadout
## replaces the held weapon in place, spawn_in on a factory soldier, nanobot particles run alongside.

const BodyAssembly = preload("res://scripts/game/body_assembly.gd")
const SoldierFactory = preload("res://scripts/game/soldier_factory.gd")
const WeaponModels = preload("res://scripts/game/weapon_models.gd")

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func _box(n: String, y: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	var bm := BoxMesh.new()
	bm.size = Vector3(0.4, 0.8, 0.3)
	mi.mesh = bm
	mi.position.y = y
	mi.material_override = mat
	return mi


func _all_materials(n: Node) -> Array:
	var out: Array = []
	for m in n.find_children("*", "MeshInstance3D", true, false):
		out.append((m as MeshInstance3D).material_override)
	return out


func _run() -> void:
	await process_frame
	var ba: Node = BodyAssembly.new()
	ba.set("particles", false)
	root.add_child(ba)
	ba.set_process(false)
	check(get_first_node_in_group("body_assembly") == ba, "joins group body_assembly")

	var red := StandardMaterial3D.new()
	red.albedo_color = Color(1, 0, 0)
	var thing := Node3D.new()
	root.add_child(thing)
	thing.add_child(_box("Low", 0.4, red))
	thing.add_child(_box("High", 1.2, null))
	var finished: Array = []
	ba.connect("assembly_finished", func(n: Node3D) -> void: finished.append(n))
	var gone: Array = []
	ba.connect("disassembled", func(n: Node3D) -> void: gone.append(n))

	ba.call("assemble", thing, 1.0)
	var low := thing.get_node("Low") as MeshInstance3D
	check(low.material_override is ShaderMaterial, "assembly material swapped in")
	var sm := low.material_override as ShaderMaterial
	check(sm.get_shader_parameter("albedo") == Color(1, 0, 0), "original albedo copied")
	var hr: Vector2 = BodyAssembly.height_range(thing)
	check(is_equal_approx(hr.x, 0.0) and is_equal_approx(hr.y, 1.6), "height range " + str(hr))
	ba.call("step", 0.5)
	check(absf(float(ba.call("fill_of", thing)) - 0.5) < 0.01, "fill halfway")
	check(bool(ba.call("is_running", thing)), "running")
	ba.call("step", 0.6)
	check(low.material_override == red and (thing.get_node("High") as MeshInstance3D).material_override == null, "materials restored exactly")
	check(finished == [thing] and thing.visible, "assembly_finished and visible")

	ba.call("disassemble", thing)
	ba.call("step", 0.5)
	check(float(ba.call("fill_of", thing)) > 0.4 and float(ba.call("fill_of", thing)) < 0.6, "disassemble drains")
	ba.call("step", 0.6)
	check(not thing.visible and gone == [thing] and low.material_override == red, "disassembled: hidden and restored")

	# A second run on the same node replaces the first and still restores the originals.
	ba.call("assemble", thing, 1.0)
	ba.call("assemble", thing, 1.0)
	check(int(ba.call("active_count")) == 1, "one run per node")
	ba.call("step", 1.1)
	check(low.material_override == red, "restored after a restart")

	# Loadout swap on a factory soldier.
	var f: Node = SoldierFactory.new()
	root.add_child(f)
	var body: Node3D = f.call("build_soldier", "red", {})
	root.add_child(body)
	var before := _all_materials(body)
	var old: Node3D = body.get_meta("weapon") if body.has_meta("weapon") else null
	check(old != null, "factory soldier holds a weapon")
	var wm: Object = WeaponModels.new()
	var smg: Node3D = wm.call("build_weapon", "smg", "red")
	check(smg != null, "built a new weapon")
	var parent := old.get_parent() if old != null else null
	ba.call("swap_loadout", body, smg)
	ba.call("step", 0.5)
	await process_frame
	check(not is_instance_valid(old) or old.is_queued_for_deletion(), "old weapon freed")
	check(smg.get_parent() == parent and body.get_meta("weapon") == smg, "new weapon in the old one's place")
	check(bool(ba.call("is_running", smg)), "new weapon assembling")
	ba.call("step", 1.0)
	check(not (smg.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).material_override is ShaderMaterial, "new weapon restored")

	# Spawn in and the death hand off from anim_reactions (one argument).
	var b2: Node3D = f.call("build_soldier", "blue", {})
	root.add_child(b2)
	var b2_before := _all_materials(b2)
	ba.call("spawn_in", b2)
	ba.call("step", 2.0)
	check(_all_materials(b2) == b2_before, "spawn_in restores every material")
	ba.call("disassemble", b2)
	ba.call("step", 2.0)
	check(not b2.visible, "death disassembly hides the body")

	# With particles on, the D15 effect runs without hiding the body.
	ba.set("particles", true)
	var b3: Node3D = f.call("build_soldier", "blue", {})
	root.add_child(b3)
	ba.call("assemble", b3, 0.2)
	check(b3.visible and get_nodes_in_group("nanobot_fx").size() >= 1, "particles run and the body stays visible")
	for i in 30:
		await process_frame
	ba.call("step", 0.3)
	check(b3.visible, "body visible after the run")
	check(before.size() > 0, "factory soldier has meshes")

	root.remove_child(ba)
	ba.free()
	print("PASS test_body_assembly" if failures == 0 else "FAIL test_body_assembly (%d)" % failures)
	quit(0 if failures == 0 else 1)
