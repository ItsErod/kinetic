extends SceneTree
## Headless self test for rerouted job c95: scripts/game/viewmodel_camera.gd.
## Run: godot --headless --path godot -s res://tests/duet/test_viewmodel_camera.gd (exits 0 on pass).

const ViewmodelCamera = preload("res://scripts/game/viewmodel_camera.gd")
const ViewmodelArms = preload("res://scripts/game/viewmodel_arms.gd")
const DuetMaterials = preload("res://scripts/game/duet_materials.gd")
const AnimTuning = preload("res://scripts/game/anim_tuning.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var bit := 1 << (AnimTuning.SHADE_VM_LAYER - 1)
	var world := Node3D.new()
	root.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.fog_enabled = true
	env.volumetric_fog_enabled = true
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var cam := Camera3D.new()
	cam.add_to_group("player_camera")
	cam.fov = 90.0
	cam.position = Vector3(1, 1.7, 2)
	world.add_child(cam)
	cam.current = true
	var vc: Node = ViewmodelCamera.new()
	root.add_child(vc)
	for i in 3:
		await process_frame
	check(vc.is_in_group("viewmodel_camera"), "joins group viewmodel_camera")
	check(vc.call("overlay_active"), "overlay active with a player camera")
	check(cam.cull_mask & bit == 0, "player camera stops drawing the viewmodel layer")
	var oc: Camera3D = vc.call("vm_camera")
	check(oc.cull_mask == bit, "overlay camera sees only layer 18")
	check(is_equal_approx(oc.fov, AnimTuning.VM_OVERLAY_FOV), "overlay fov is narrow: " + str(oc.fov))
	check(oc.global_transform.origin.distance_to(cam.global_transform.origin) < 0.001, "overlay follows the camera")
	cam.rotation_degrees = Vector3(-20, 35, 0)
	cam.position = Vector3(4, 2, -3)
	await process_frame
	await process_frame
	check(oc.global_transform.is_equal_approx(cam.global_transform), "overlay follows camera turns")
	check(is_equal_approx(ViewmodelCamera.fov_for(40.0), 40.0), "ads past the narrow fov narrows the overlay")
	check(is_equal_approx(ViewmodelCamera.fov_for(100.0), AnimTuning.VM_OVERLAY_FOV), "wide fov keeps 55")
	var oe: Environment = oc.environment
	check(oe != null and oe != env, "overlay has its own environment copy")
	if oe != null:
		check(oe.background_mode == Environment.BG_CLEAR_COLOR, "overlay background is clear")
		check(not oe.fog_enabled and not oe.volumetric_fog_enabled, "no fog in the overlay")
		check(oe.ambient_light_source == Environment.AMBIENT_SOURCE_SKY, "ambient still comes from the sky")
		check(oe.tonemap_mode == env.tonemap_mode, "same tonemap as the world")
	var vp: SubViewport = vc.get("viewport")
	check(vp.transparent_bg and not vp.own_world_3d, "shares the world with a clear background")
	var lyr: CanvasLayer = vc.get("layer")
	check(lyr.layer < 0, "overlay draws below the HUD")
	# A real viewmodel: muzzle flash range and the team dot.
	var vm: Node = ViewmodelArms.new()
	world.add_child(vm)
	for i in 3:
		await process_frame
	var ml: Variant = vm.get("muzzle_light")
	if ml is OmniLight3D:
		check(is_equal_approx((ml as OmniLight3D).omni_range, AnimTuning.VM_FLASH_RANGE), "muzzle flash range 6")
	else:
		check(false, "viewmodel has a muzzle light")
	check(DuetMaterials.make("sight_dot", "blue").emission.is_equal_approx(DuetMaterials.TEAM_BLUE), "blue dot")
	check(DuetMaterials.make("sight_dot", "").emission.is_equal_approx(DuetMaterials.TEAM_RED), "dot red by default")
	# Disabling falls back to the main camera.
	vc.set("enabled", false)
	await process_frame
	check(cam.cull_mask & bit != 0, "disabled: player camera draws the viewmodel again")
	check(not lyr.visible, "disabled: overlay hidden")
	vc.set("enabled", true)
	await process_frame
	check(cam.cull_mask & bit == 0, "enabled again")
	vc.queue_free()
	await process_frame
	await process_frame
	check(cam.cull_mask & bit != 0, "freed: player camera restored")
	world.queue_free()
	await process_frame
	await process_frame
	if failures == 0:
		print("PASS test_viewmodel_camera")
		quit(0)
	else:
		print("FAILED test_viewmodel_camera: " + str(failures))
		quit(1)
