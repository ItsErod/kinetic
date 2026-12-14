extends SceneTree
## Headless self test for D26: scripts/game/soldier_factory.gd and scripts/game/anim_aim.gd.
## Run: godot --headless --path godot -s res://tests/duet/test_soldier_factory.gd (exits 0 on pass).

const SoldierFactory = preload("res://scripts/game/soldier_factory.gd")
const AnimAim = preload("res://scripts/game/anim_aim.gd")
const AnimTuning = preload("res://scripts/game/anim_tuning.gd")

var failures := 0


class FakeBot:
	extends CharacterBody3D
	var attached: Node = null
	var attached_fp := true

	func get_anim_state() -> Dictionary:
		return {"speed": 9.0, "sprinting": true, "on_floor": true, "look_pitch": 0.0}

	func attach_body(b: Node, first_person: bool) -> void:
		attached = b
		attached_fp = first_person
		add_child(b)


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func layers_ok(n: Node, want: int) -> bool:
	var ok := true
	for c in n.get_children():
		if c is VisualInstance3D and (c as VisualInstance3D).layers != want:
			print("  wrong layer on " + str(c.get_path()) + ": " + str((c as VisualInstance3D).layers))
			ok = false
		if not layers_ok(c, want):
			ok = false
	return ok


## A factory soldier standing at x, its controller fed by hand.
func make(factory: Node, team: String, x: float, armor: Dictionary = {}) -> Node3D:
	var s: Node3D = factory.call("build_soldier", team, armor)
	s.position = Vector3(x, 0, 0)
	var ac: AnimationTree = SoldierFactory.controller_of(s)
	ac.set("load_external", false)
	root.add_child(s)
	ac.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	ac.set_process(false)
	return s


func feed(s: Node3D, inputs: Dictionary, frames: int) -> void:
	var ac: AnimationTree = SoldierFactory.controller_of(s)
	for i in frames:
		ac.call("update", inputs, 1.0 / 60.0)
		ac.advance(1.0 / 60.0)
		await process_frame


func att(s: Node3D, bone: String) -> Node3D:
	var sk: Skeleton3D = s.get("skeleton")
	return sk.get_node(bone + "Part") as Node3D


func local_pos(s: Node3D, bone: String) -> Vector3:
	return s.global_transform.affine_inverse() * att(s, bone).global_position


## How far up the head looks: the y of the head's forward (-Z) direction in body space.
func head_up(s: Node3D) -> float:
	var b: Basis = (s.global_transform.affine_inverse() * att(s, "Head").global_transform).basis
	return (b * Vector3(0, 0, -1)).normalized().y


func _run() -> void:
	await process_frame
	var factory: Node = SoldierFactory.new()
	root.add_child(factory)
	await process_frame
	check(get_first_node_in_group("soldier_factory") == factory, "factory in group soldier_factory")
	check(factory.has_method("build_soldier"), "build_soldier exists")

	# Split helper: the spread adds up to the full pitch and clamps.
	var split: Dictionary = AnimAim.pitch_split(deg_to_rad(40.0))
	var total := 0.0
	for b in split:
		total += float(split[b])
	check(absf(total - 40.0) < 0.01, "pitch split adds up to the pitch, got " + str(total))
	var big: Dictionary = AnimAim.pitch_split(deg_to_rad(120.0))
	check(absf(float(big["Head"]) - AnimTuning.AIM_PITCH_MAX * float(AnimTuning.AIM_PITCH_SPREAD["Head"])) < 0.01,
		"pitch split clamps")

	# Build red and blue.
	var red := make(factory, "red", 0.0)
	var blue := make(factory, "blue", 2.0)
	check(red.has_method("set_anim_state"), "result has set_anim_state")
	check(str(red.get("team")) == "red" and str(blue.get("team")) == "blue", "teams set")
	check(bool(red.get_meta("third_person", false)), "third_person meta")
	var want := 1 << (AnimTuning.BODY_LAYER_THIRD_PERSON - 1)
	check(layers_ok(red, want), "every visual on layer 20")
	check(SoldierFactory.controller_of(red) != null, "controller present")
	var sk: Skeleton3D = red.get("skeleton")
	var parkour := 0
	var aims := 0
	var parkour_i := -1
	var aim_i := -1
	for i in sk.get_child_count():
		var c := sk.get_child(i)
		if c.is_in_group("anim_parkour"):
			parkour += 1
			parkour_i = i
		if c.is_in_group("anim_aim"):
			aims += 1
			aim_i = i
	check(parkour == 1 and aims == 1, "one parkour and one aim layer, got " + str(parkour) + " and " + str(aims))
	check(parkour_i < aim_i, "aim runs after the parkour layer")
	check(SoldierFactory.aim_of(red) != null, "aim_of finds it")
	check(int((factory.call("get_stats") as Dictionary)["built"]) == 2, "stats count builds")
	check(red.call("set_anim_state", {"speed": 0.0}) == true, "set_anim_state forwards to the controller")

	# Look pitch: up raises the head's gaze, down lowers it.
	await feed(red, {"speed": 0.0, "look_pitch": 0.0}, 10)
	var level := head_up(red)
	await feed(red, {"speed": 0.0, "look_pitch": 0.7}, 10)
	var up := head_up(red)
	await feed(red, {"speed": 0.0, "look_pitch": -0.7}, 10)
	var down := head_up(red)
	check(up > level + 0.3, "looking up raises the gaze: " + str(level) + " to " + str(up))
	check(down < level - 0.3, "looking down lowers the gaze: " + str(level) + " to " + str(down))

	# Aim raises the right hand toward the shoulder.
	await feed(red, {"speed": 0.0, "aim_amount": 0.0}, 20)
	var hand_low := local_pos(red, "RightHand")
	await feed(red, {"speed": 0.0, "aim_amount": 1.0, "aiming": true}, 30)
	var hand_aim := local_pos(red, "RightHand")
	check(hand_aim.y > hand_low.y + 0.05, "aiming raises the right hand: " + str(hand_low) + " to " + str(hand_aim))
	var aim: Node = SoldierFactory.aim_of(red)
	check(float((aim.get("amounts") as Dictionary)["aim"]) > 0.9, "aim amount reaches 1")

	# Firing kicks, then settles.
	await feed(red, {"speed": 0.0, "aim_amount": 1.0, "firing": true}, 1)
	check(float((aim.get("amounts") as Dictionary)["kick"]) > 1.0, "firing kicks the chest")
	await feed(red, {"speed": 0.0, "aim_amount": 1.0, "firing": false}, 30)
	check(float((aim.get("amounts") as Dictionary)["kick"]) < 0.05, "kick settles")

	# Reload drops the aim on the support side.
	await feed(red, {"speed": 0.0, "aim_amount": 1.0, "reloading": true}, 30)
	check(float((aim.get("amounts") as Dictionary)["reload"]) > 0.9, "reload weight")

	# Turn lean is capped.
	await feed(red, {"speed": 0.0, "turn_rate": 50.0}, 2)
	check(absf(float((aim.get("amounts") as Dictionary)["lean"])) <= AnimTuning.AIM_TURN_LEAN_MAX + 0.01,
		"turn lean capped")

	# Parkour states fade the aim out.
	await feed(red, {"speed": 8.0, "sliding": true, "aim_amount": 1.0}, 30)
	check(float((aim.get("amounts") as Dictionary)["aim"]) < 0.01, "slide fades the aim out")
	await feed(red, {"speed": 0.0, "dead": true, "aim_amount": 1.0}, 30)
	check(float((aim.get("amounts") as Dictionary)["aim"]) < 0.01, "dead fades the aim out")

	# Armor override and an unknown team.
	var custom := make(factory, "", 4.0, {"helmet": "recon", "legs": "none"})
	var kit: Dictionary = custom.call("get_armor")
	check(str(kit.get("helmet", "")) == "recon", "armor override helmet")
	check(not kit.has("legs") or str(kit["legs"]) == "none" or str(kit["legs"]) == "", "armor override legs off")
	check(layers_ok(custom, want), "custom armor on layer 20")

	# attach_to: follows a bot's get_anim_state and uses attach_body(body, false).
	var bot := FakeBot.new()
	bot.set_meta("team", "blue")
	bot.position = Vector3(6, 0, 0)
	root.add_child(bot)
	var s: Node3D = factory.call("attach_to", bot)
	check(bot.attached == s and bot.attached_fp == false, "attach_to uses attach_body(body, false)")
	check(s.get_parent() == bot, "soldier under the bot")
	check(str(s.get("team")) == "blue", "team from the bot meta")
	check(bot.get_meta("soldier") == s, "soldier meta on the bot")
	for i in 40:
		await process_frame
	var ac: AnimationTree = SoldierFactory.controller_of(s)
	check(str(ac.get("state")) == "sprint", "attached soldier follows the bot into sprint, got " + str(ac.get("state")))

	print("test_soldier_factory: " + ("PASS" if failures == 0 else "FAIL (" + str(failures) + ")"))
	quit(0 if failures == 0 else 1)
