extends SceneTree
## Headless self test for D41 (inbox M4): the realistic look rules for Duet's visuals.
##   1. No retro look in the code: no nearest filtering, dithering, PSX or low poly rules in godot/scripts/game and
##      in Duet's tablet pages.
##   2. At run time, every material on a third person soldier, the first person viewmodel and the tablet arm is a
##      realistic Duet preset (duet_materials.gd), filtered linear with mipmaps and anisotropy, with no dither fade.
## Checks values only: no rendering, no screenshots.
## Run: godot --headless --path godot -s res://tests/duet/test_visual_rules.gd (exits 0 on pass).

const SoldierFactory = preload("res://scripts/game/soldier_factory.gd")
const SoldierShading = preload("res://scripts/game/soldier_shading.gd")
const FpShading = preload("res://scripts/game/fp_shading.gd")
const ViewmodelArms = preload("res://scripts/game/viewmodel_arms.gd")
const TabletArm = preload("res://scripts/game/tablet_arm.gd")

const SCAN_DIRS: Array[String] = ["res://scripts/game/"]
const SCAN_FILES: Array[String] = ["res://scripts/tablet/page_loadout.gd", "res://scripts/tablet/page_stats.gd",
	"res://scripts/tablet/page_map.gd"]
## Lower case fragments that mean a retro look rule. Built from pieces so this test does not match itself.
var banned: Array[String] = ["texture_filter_" + "nearest", "dith" + "er", "ps" + "x", "low " + "poly",
	"low" + "poly", "low-" + "poly", "350 " + "tri", "vertex " + "snap", "affine " + "texture"]

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func scan_file(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		check(false, "can read " + path)
		return
	var n := 0
	while not f.eof_reached():
		n += 1
		var line := f.get_line().to_lower()
		for b in banned:
			check(not line.contains(b), path + ":" + str(n) + " has retro look wording (" + b + ")")


func scan_dir(dir_path: String) -> int:
	var count := 0
	var d := DirAccess.open(dir_path)
	if d == null:
		check(false, "can open " + dir_path)
		return 0
	for file in d.get_files():
		if file.ends_with(".gd"):
			scan_file(dir_path + file)
			count += 1
	return count


func materials_of(root: Node, skip_items: bool = false) -> Array[Material]:
	var out: Array[Material] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if skip_items and n != root and n.has_meta("weapon_id"):
			continue
		if n is MeshInstance3D:
			var mi: MeshInstance3D = n
			if mi.material_override != null:
				out.append(mi.material_override)
			if mi.mesh != null:
				for s in mi.mesh.get_surface_count():
					var m := mi.get_active_material(s)
					if m != null and not out.has(m):
						out.append(m)
		for c in n.get_children():
			stack.append(c)
	return out


## At most one emissive accent per item (docs/kb/modeling-reference.md). A held weapon (a node with meta weapon_id,
## from game/weapon_models.gd) is its own item, checked on its own.
func check_one_accent(label: String, root: Node) -> void:
	var glowing: Array[Material] = []
	for m in materials_of(root, true):
		if m is StandardMaterial3D and (m as StandardMaterial3D).emission_enabled and not glowing.has(m):
			glowing.append(m)
	check(glowing.size() <= 1, label + " has at most one emissive accent, got " + str(glowing.size()))
	for w in root.find_children("*", "Node3D", true, false):
		if w.has_meta("weapon_id"):
			check_one_accent(label + " weapon " + str(w.get_meta("weapon_id")), w)


func check_materials(label: String, root: Node) -> void:
	var mats := materials_of(root)
	check(mats.size() > 0, label + " has materials")
	check_one_accent(label, root)
	for m in mats:
		var chain: Material = m
		while chain != null:
			if chain is StandardMaterial3D:
				var sm: StandardMaterial3D = chain
				check(sm.has_meta("duet_kind"), label + " material is a Duet preset")
				check(sm.texture_filter == BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC,
					label + " " + str(sm.get_meta("duet_kind", "?")) + " filters linear with mipmaps")
				check(sm.distance_fade_mode != BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
					and sm.distance_fade_mode != BaseMaterial3D.DISTANCE_FADE_OBJECT_DITHER, label + " has no dither fade")
			elif chain is ShaderMaterial:
				var code := (chain as ShaderMaterial).shader.code.to_lower()
				check(not code.contains("dith" + "er"), label + " shader has no dithering")
			chain = chain.next_pass


func _run() -> void:
	await process_frame
	var scanned := 0
	for d in SCAN_DIRS:
		scanned += scan_dir(d)
	for f in SCAN_FILES:
		scan_file(f)
	check(scanned >= 20, "scanned the game scripts, got " + str(scanned))

	var world := Node3D.new()
	root.add_child(world)
	var player := Node3D.new()
	player.add_to_group("player")
	player.set_meta("team", "blue")
	world.add_child(player)
	var cam := Camera3D.new()
	cam.add_to_group("player_camera")
	world.add_child(cam)
	var factory: Node = SoldierFactory.new()
	world.add_child(factory)
	var soldiers: Array[Node3D] = []
	for team in ["red", "blue", ""]:
		var s: Node3D = factory.call("build_soldier", team)
		world.add_child(s)
		soldiers.append(s)
	var vm: Node = ViewmodelArms.new()
	vm.set("read_input", false)
	world.add_child(vm)
	var tablet: Node = TabletArm.new()
	world.add_child(tablet)
	world.add_child(SoldierShading.new())
	world.add_child(FpShading.new())
	for i in 4:
		await process_frame

	for i in soldiers.size():
		check_materials("soldier " + str(i), soldiers[i])
	check_materials("viewmodel rig", vm.get("rig"))
	check_materials("viewmodel arms", vm.get("arms"))
	var tbody: Variant = tablet.get("body")
	if tbody is Node:
		check_materials("tablet arm", tbody as Node)

	world.queue_free()
	print("test_visual_rules: " + ("PASS" if failures == 0 else "FAIL (" + str(failures) + ")"))
	quit(0 if failures == 0 else 1)
