extends SceneTree
## Headless self test for D39: scripts/game/duet_materials.gd and scripts/game/fp_shading.gd (first person body and
## viewmodel shading). Checks material values only: no rendering, no screenshots.
## Run: godot --headless --path godot -s res://tests/duet/test_fp_shading.gd (exits 0 on pass).

const DuetMaterials = preload("res://scripts/game/duet_materials.gd")
const FpShading = preload("res://scripts/game/fp_shading.gd")
const ViewmodelArms = preload("res://scripts/game/viewmodel_arms.gd")
const SoldierBody = preload("res://scripts/game/soldier_body.gd")
const AnimTuning = preload("res://scripts/game/anim_tuning.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func layers_all(n: Node, want: int) -> bool:
	if n is VisualInstance3D and (n as VisualInstance3D).layers != want:
		return false
	for c in n.get_children():
		if not layers_all(c, want):
			return false
	return true


func _run() -> void:
	await process_frame

	# --- Presets ---
	for kind in DuetMaterials.kinds():
		var m := DuetMaterials.make(kind, "red")
		check(m != null and str(m.get_meta("duet_kind", "")) == kind, kind + " builds")
		check(m.texture_filter == BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC,
			kind + " uses linear anisotropic filtering")
	var plate := DuetMaterials.make("armor_plate")
	check(plate.albedo_color.is_equal_approx(DuetMaterials.PLATE), "armor plate is the locked matte black")
	check(plate.roughness > 0.5 and plate.metallic == 0.0, "armor plate is matte")
	check(plate.detail_enabled and plate.detail_mask != null, "armor plate has scuffed edges")
	var fabric := DuetMaterials.make("fabric")
	check(fabric.normal_enabled and fabric.normal_texture == DuetMaterials.woven_normal(), "fabric has the woven normal")
	var woven := DuetMaterials.woven_normal().get_image()
	check(woven.get_width() == 64, "woven normal is 64 px")
	check(not woven.get_pixel(1, 4).is_equal_approx(woven.get_pixel(4, 4)), "woven normal has relief")
	check(DuetMaterials.make("glove").roughness >= 0.75, "gloves are rough rubber")
	var visor := DuetMaterials.make("visor", "blue")
	check(visor.roughness < 0.15 and visor.clearcoat_enabled, "visor is glossy")
	check(visor.emission.b > visor.emission.r, "blue visor glows blue")
	check(DuetMaterials.make("trim", "red").emission.is_equal_approx(DuetMaterials.TEAM_RED), "red trim is #E3262E")
	check(DuetMaterials.make("trim", "blue").emission.is_equal_approx(DuetMaterials.TEAM_BLUE), "blue trim is #2E7DFF")
	check(DuetMaterials.make("blade").metallic == 1.0, "blade is steel")
	check(not DuetMaterials.make("team_band", "red").emission_enabled, "team bands are paint, not light")
	check(DuetMaterials.make("fabric").albedo_color.is_equal_approx(DuetMaterials.FATIGUES), "fatigues are charcoal")
	check(DuetMaterials.make("cerakote").detail_enabled, "cerakote shows edge wear")
	var wear := DuetMaterials.make("cerakote").detail_albedo.get_image().get_pixel(0, 0)
	check(wear.v > DuetMaterials.FABRIC.v, "worn edges are lighter than the base")
	check(not DuetMaterials.apply(StandardMaterial3D.new(), "nope"), "unknown kind is refused")
	# apply rewrites in place and clears what the old preset had.
	var reused := DuetMaterials.make("visor")
	DuetMaterials.apply(reused, "fabric")
	check(not reused.emission_enabled and not reused.clearcoat_enabled, "apply clears the old preset")
	var rim := DuetMaterials.set_rim(plate, "red", 0.2)
	check(rim != null and plate.next_pass == rim, "rim pass is added")
	check(DuetMaterials.set_rim(plate, "blue", 0.3) == rim, "rim pass is reused")
	check(Color(rim.get_shader_parameter("rim_color")).is_equal_approx(DuetMaterials.TEAM_BLUE), "rim takes the team")
	DuetMaterials.set_rim(plate, "", 0.0)
	check(plate.next_pass == null, "rim pass is removed at 0")

	# --- Viewmodel and first person body ---
	var world := Node3D.new()
	root.add_child(world)
	var player := Node3D.new()
	player.add_to_group("player")
	player.set_meta("team", "red")
	world.add_child(player)
	var cam := Camera3D.new()
	cam.add_to_group("player_camera")
	world.add_child(cam)
	var vm: Node = ViewmodelArms.new()
	vm.set("read_input", false)
	world.add_child(vm)
	var holder := BodyHolder.new()
	holder.add_to_group("fp_body")
	holder.body = SoldierBody.new()
	holder.add_child(holder.body)
	world.add_child(holder)
	var shading: Node = FpShading.new()
	world.add_child(shading)
	for i in 3:
		await process_frame
	var mats: Dictionary = vm.get("_mats")
	check(str((mats["sleeve"] as Material).get_meta("duet_kind", "")) == "fabric", "sleeves are woven fabric")
	check(str((mats["metal"] as Material).get_meta("duet_kind", "")) == "cerakote", "carbine is worn cerakote")
	check((mats["glove"] as Material).next_pass != null, "gloves carry the faint team rim")
	check((mats["polymer"] as Material).next_pass == null, "the weapon has no rim")
	check((mats["strip"] as StandardMaterial3D).albedo_color.is_equal_approx(DuetMaterials.band_color("red")),
		"viewmodel sleeve band is painted red")
	check(not (mats["strip"] as StandardMaterial3D).emission_enabled, "viewmodel band does not glow")
	var want := 1 << (AnimTuning.SHADE_VM_LAYER - 1)
	check(layers_all(vm.get("rig"), want) and layers_all(vm.get("arms"), want), "viewmodel is on layer 18")
	var body: Node = holder.body
	check((body.call("material", "armor") as StandardMaterial3D).albedo_color.is_equal_approx(DuetMaterials.PLATE),
		"first person body armor is matte black")
	check((body.call("material", "armor") as Material).next_pass == null, "first person body has no rim")
	# The viewmodel's own team code uses older colours: the shading puts the locked trim back.
	vm.call("set_team", "red")
	await process_frame
	await process_frame
	check((mats["strip"] as StandardMaterial3D).albedo_color.is_equal_approx(DuetMaterials.band_color("red")),
		"band drift is fixed")
	# Team change reshades.
	player.set_meta("team", "blue")
	await process_frame
	await process_frame
	check((mats["strip"] as StandardMaterial3D).albedo_color.is_equal_approx(DuetMaterials.band_color("blue")),
		"team change reshades")

	# --- Wall lowering ---
	shading.set_process(false)
	shading.set_physics_process(false)
	check(FpShading.wall_target(0.2) == 1.0 and FpShading.wall_target(2.0) == 0.0, "wall target ends")
	check(FpShading.wall_target(0.55) > 0.0 and FpShading.wall_target(0.55) < 1.0, "wall target blends")
	var rig: Node3D = vm.get("rig")
	for i in 90:
		vm.call("step", 1.0 / 60.0, {})   # let the equip finish
		shading.call("step_wall", 1.0 / 60.0, INF)
	var up_fwd := -rig.transform.basis.z
	for i in 60:
		vm.call("step", 1.0 / 60.0, {})
		shading.call("step_wall", 1.0 / 60.0, 0.3)
	check(float(shading.get("wall_amount")) > 0.95, "close wall lowers the weapon, got " + str(shading.get("wall_amount")))
	var down_fwd := -rig.transform.basis.z
	check(down_fwd.y < up_fwd.y - 0.3, "weapon points down at a wall " + str(up_fwd) + " " + str(down_fwd) + " parent " + str(rig.get_parent() == cam) + " vm " + str(shading.get("viewmodel")))
	# Without a fresh viewmodel step the offset is not stacked again.
	var before := rig.transform
	shading.call("step_wall", 1.0 / 60.0, 0.3)
	check(rig.transform.is_equal_approx(before), "offset is not stacked without a viewmodel step")
	for i in 90:
		vm.call("step", 1.0 / 60.0, {})
		shading.call("step_wall", 1.0 / 60.0, INF)
	check(float(shading.get("wall_amount")) == 0.0, "weapon comes back up")
	var vcam := Camera3D.new()
	vcam.add_to_group(AnimTuning.SHADE_VM_CAMERA_GROUP)
	world.add_child(vcam)
	for i in 30:
		shading.call("step_wall", 1.0 / 60.0, 0.3)
	check(float(shading.get("wall_amount")) == 0.0, "a viewmodel camera turns the lowering off")
	vcam.queue_free()

	# --- Wall probe (physics) ---
	shading.set_physics_process(true)
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4, 4, 0.2)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(0, 0, -0.6)
	world.add_child(wall)
	for i in 6:
		await physics_frame
	var dist := float(shading.get("wall_distance"))
	check(absf(dist - 0.5) < 0.05, "probe finds the wall 0.5 m ahead, got " + str(dist))
	wall.position = Vector3(0, 0, -5)
	for i in 6:
		await physics_frame
	check(float(shading.get("wall_distance")) == INF, "nothing in range reads as INF")

	world.queue_free()
	print("test_fp_shading: " + ("PASS" if failures == 0 else "FAIL (" + str(failures) + ")"))
	quit(0 if failures == 0 else 1)


class BodyHolder:
	extends Node
	var body: Node = null
