extends SceneTree
## Headless self test for D30: scripts/game/anim_events.gd (animation event bus).
## Run: godot --headless --path godot -s res://tests/duet/test_anim_events.gd (exits 0 on pass).

const AnimEvents = preload("res://scripts/game/anim_events.gd")
const ViewmodelArms = preload("res://scripts/game/viewmodel_arms.gd")
const SoldierFactory = preload("res://scripts/game/soldier_factory.gd")
const AnimTuning = preload("res://scripts/game/anim_tuning.gd")

var failures := 0
var log: Array = []


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func listen(ev: Node) -> void:
	ev.connect("footstep", func(r: Node, foot: String, surface: String, k: float) -> void:
		log.append(["footstep", r, foot, surface, k]))
	for name in ["reload_mag_out", "reload_mag_in", "reload_bolt", "weapon_raise", "weapon_lower"]:
		ev.connect(name, func(r: Node) -> void: log.append([name, r]))
	ev.connect("shell_eject", func(r: Node, p: Vector3, d: Vector3) -> void: log.append(["shell_eject", r, p, d]))
	ev.connect("body_land", func(r: Node, k: float) -> void: log.append(["body_land", r, k]))


func names() -> Array:
	var out: Array = []
	for e in log:
		out.append(e[0])
	return out


func drive(ev: Node, ctrl: FakeCtrl, state: String, pos: float, inputs: Dictionary, dt: float = 0.1) -> void:
	ctrl.state = state
	ctrl.pos = pos
	ctrl.last_inputs = inputs
	ev.call("step_controller", ctrl, dt)


func _run() -> void:
	await process_frame
	# --- Pure helpers ---
	check(AnimEvents.crossed(0.2, 0.6, 0.5), "crossed forward")
	check(not AnimEvents.crossed(0.2, 0.4, 0.5), "not crossed")
	check(AnimEvents.crossed(0.9, 0.1, 0.0), "crossed the wrap at 0")
	check(not AnimEvents.crossed(0.95, 0.05, 0.5), "wrap does not cross the middle")
	check(AnimEvents.step_strength(2.0, "crouch") < AnimEvents.step_strength(7.0, "sprint"), "crouch steps are softer")
	var metal := Node.new()
	metal.set_meta("surface", "metal")
	var grate := Node.new()
	grate.add_to_group("grate")
	check(AnimEvents.surface_of(metal) == "metal", "surface from meta")
	check(AnimEvents.surface_of(grate) == "grate", "surface from group")
	var plain := Node.new()
	check(AnimEvents.surface_of(plain) == "concrete", "default surface is concrete")
	metal.free()
	grate.free()
	plain.free()

	var world := Node3D.new()
	root.add_child(world)
	var ev: Node = AnimEvents.new()
	ev.set("probe_surface", false)
	world.add_child(ev)
	listen(ev)
	check(get_first_node_in_group("anim_events") == ev, "in group anim_events")
	check(not ev.is_in_group("game_events"), "leaves game_events to the event bridge")
	check(not bool(ev.call("emit_event", "nope", [])), "unknown event refused")

	# --- A controller, driven by hand ---
	var carrier := Node3D.new()
	world.add_child(carrier)
	var body := Node3D.new()
	carrier.add_child(body)
	carrier.set_meta("soldier", body)
	var ctrl := FakeCtrl.new()
	body.add_child(ctrl)
	check(AnimEvents.runner_of(ctrl) == carrier, "runner is the carrier")
	ev.set_process(false)
	drive(ev, ctrl, "walk", 0.1, {"speed": 3.0})
	drive(ev, ctrl, "walk", 0.4, {"speed": 3.0})
	drive(ev, ctrl, "walk", 0.6, {"speed": 3.0})
	drive(ev, ctrl, "walk", 0.95, {"speed": 3.0})
	drive(ev, ctrl, "walk", 0.05, {"speed": 3.0})
	check(names() == ["footstep", "footstep"], "two footsteps over a cycle, got " + str(names()))
	if log.size() == 2:
		check(str(log[0][2]) == "right" and str(log[1][2]) == "left", "right foot at half, left at the loop")
		check(log[0][1] == carrier and str(log[0][3]) == "concrete", "footstep runner and surface")
		check(float(log[0][4]) > 0.0, "footstep has strength")
	log.clear()
	drive(ev, ctrl, "fall", 0.0, {"vertical_speed": -9.0})
	drive(ev, ctrl, "fall", 0.3, {"vertical_speed": -9.0})
	drive(ev, ctrl, "idle", 0.0, {})
	check(names() == ["body_land"] and absf(float(log[0][2]) - 1.0) < 0.01, "landing at full strength, got " + str(log))
	log.clear()
	drive(ev, ctrl, "sprint", 0.0, {"speed": 7.0})
	drive(ev, ctrl, "walk", 0.0, {"speed": 3.0})
	check(names() == ["weapon_lower", "weapon_raise"], "sprint lowers then raises, got " + str(names()))
	log.clear()
	for i in 24:
		drive(ev, ctrl, "idle", 0.0, {"reloading": i < 20})
	check(names() == ["reload_mag_out", "reload_mag_in", "reload_bolt"], "reload timeline, got " + str(names()))
	log.clear()
	drive(ev, ctrl, "idle", 0.0, {"firing": true})
	drive(ev, ctrl, "idle", 0.0, {"firing": true})
	drive(ev, ctrl, "idle", 0.0, {"firing": false})
	check(names() == ["shell_eject"], "a firing edge ejects a shell, got " + str(names()))
	log.clear()
	drive(ev, ctrl, "idle", 0.0, {"shots": 2})
	drive(ev, ctrl, "idle", 0.0, {"shots": 5})
	check(names().count("shell_eject") == 3, "shot counter ejects one shell per shot, got " + str(names()))
	log.clear()
	ev.set_process(true)

	# --- First person: viewmodel and tablet ---
	var player := Node3D.new()
	player.add_to_group("player")
	world.add_child(player)
	var cam := Camera3D.new()
	cam.add_to_group("player_camera")
	world.add_child(cam)
	var vm: Node = ViewmodelArms.new()
	vm.set("read_input", false)
	world.add_child(vm)
	var tab := FakeTablet.new()
	tab.add_to_group("tablet_arm")
	world.add_child(tab)
	await process_frame
	await process_frame
	log.clear()
	vm.emit_signal("mag_out")
	vm.emit_signal("mag_in")
	vm.emit_signal("bolt_released")
	vm.emit_signal("fired")
	check(names() == ["reload_mag_out", "reload_mag_in", "reload_bolt", "shell_eject"],
		"viewmodel signals become events, got " + str(names()))
	if log.size() == 4:
		check(log[0][1] == player, "the player is the shooter")
		var rig: Node3D = vm.get("rig")
		check((log[3][2] as Vector3).distance_to(rig.global_position) < 0.3, "shell ejects at the carbine")
	log.clear()
	tab.raise = 1.0
	await process_frame
	tab.raise = 0.0
	await process_frame
	check(names() == ["weapon_lower", "weapon_raise"], "tablet up lowers the weapon and down raises it, got " + str(names()))
	log.clear()

	# --- The FootstepPhase autoload owns the player's steps ---
	var phase := FakePhase.new()
	phase.name = "FootstepPhase"
	root.add_child(phase)
	await process_frame
	phase.step.emit("left", 0.7)
	phase.landed.emit(0.5)
	check(names() == ["footstep", "body_land"] and log[0][1] == player, "FootstepPhase steps come through, got " + str(log))
	log.clear()

	# --- Real soldiers are tracked; the floor ray reads the surface ---
	var factory: Node = SoldierFactory.new()
	world.add_child(factory)
	world.add_child(factory.call("build_soldier", "red"))
	await process_frame
	check((ev.get("_tracks") as Dictionary).size() >= 1, "soldier controllers are tracked")
	ev.set("probe_surface", true)
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4, 0.2, 4)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.set_meta("surface", "metal")
	floor_body.position = Vector3(20, -0.1, 0)
	world.add_child(floor_body)
	var walker := Node3D.new()
	walker.position = Vector3(20, 0.0, 0)
	world.add_child(walker)
	for i in 4:
		await physics_frame
	check(str(ev.call("surface_under", walker)) == "metal", "floor ray reads the surface meta")

	phase.queue_free()
	world.queue_free()
	await process_frame
	print("test_anim_events: " + ("PASS" if failures == 0 else "FAIL (" + str(failures) + ")"))
	quit(0 if failures == 0 else 1)


class FakeCtrl:
	extends Node
	var state := "idle"
	var last_inputs: Dictionary = {}
	var pos := 0.0

	func clip_length(_s: String) -> float:
		return 1.0

	func play_position() -> float:
		return pos


class FakeTablet:
	extends Node3D
	var raise := 0.0


class FakePhase:
	extends Node
	signal step(foot: String, strength: float)
	signal landed(strength: float)
