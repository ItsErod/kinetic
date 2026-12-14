extends SceneTree
## D36 test: spectator_cam.gd follows the killer and restores the player camera. Headless.

const Spect = preload("res://scripts/game/spectator_cam.gd")
const Factory = preload("res://scripts/game/soldier_factory.gd")
const AnimTuning = preload("res://scripts/game/anim_tuning.gd")


class Player3D extends CharacterBody3D:
	signal respawned


class Events extends Node:
	signal died(runner: Node, killer: Node)
	signal kill(killer: Node, victim: Node, headshot: bool)


class Killer3D extends Node3D:
	var callsign := "VIPER"


func _initialize() -> void:
	_run()


func _check(ok: bool, what: String) -> bool:
	if not ok:
		print("FAIL " + what)
	return ok


func _run() -> void:
	await process_frame
	var ok := true
	var player := Player3D.new()
	player.add_to_group("player")
	root.add_child(player)
	var pcam := Camera3D.new()
	player.add_child(pcam)
	pcam.current = true
	var ev := Events.new()
	ev.add_to_group("game_events")
	root.add_child(ev)
	var spect: Node3D = Spect.new()
	root.add_child(spect)
	var cam: Camera3D = spect.get("camera")
	# A bot killer that carries a third person soldier.
	var factory: Node = Factory.new()
	root.add_child(factory)
	var bot := Node3D.new()
	bot.name = "BotAlpha"
	root.add_child(bot)
	bot.position = Vector3(10, 0, 0)
	var soldier: Node3D = factory.call("attach_to", bot, "red")
	await process_frame
	ok = _check(spect.is_in_group("spectator_cam"), "group") and ok
	var viper := Killer3D.new()
	ok = _check(Spect.callsign_of(bot) == "BotAlpha" and Spect.callsign_of(viper) == "VIPER", "callsign") and ok
	viper.free()
	var finished := [0]
	spect.connect("finished", func() -> void: finished[0] += 1)
	# Death through died(runner, killer).
	ev.died.emit(player, bot)
	ok = _check(spect.call("is_active") and cam.current and not pcam.current, "follows on death") and ok
	var followed: Node3D = spect.get("target")
	ok = _check(followed == Spect.follow_node(bot), "follows the soldier node") and ok
	var label: Label3D = spect.get("label")
	ok = _check(label.visible and label.text == "BotAlpha", "callsign label") and ok
	# Spring: after a second of following a moving killer, the camera sits near the shoulder pose and looks ahead.
	for i in 60:
		bot.position += Vector3(0, 0, -0.05)
		spect.call("step", 1.0 / 60.0)
	var pose: Array[Vector3] = Spect.desired_pose(followed.global_transform)
	var err := cam.global_position.distance_to(pose[0])
	ok = _check(err < 0.7, "spring keeps up (%.2f m)" % err) and ok
	ok = _check(cam.global_position.y > followed.global_position.y + 1.5, "camera above the killer") and ok
	var fwd := -cam.global_transform.basis.z
	ok = _check(fwd.dot((pose[1] - cam.global_position).normalized()) > 0.98, "looks past the killer") and ok
	ok = _check(label.global_position.y > followed.global_position.y + 2.0, "label above") and ok
	# Hands back after SPECT_TIME.
	spect.call("step", AnimTuning.SPECT_TIME)
	ok = _check(not spect.call("is_active") and pcam.current and not cam.current and finished[0] == 1, "hands back") and ok
	ok = _check(not label.visible, "label hidden") and ok
	# kill(killer, victim, headshot) works too, and respawn stops it early.
	ev.kill.emit(bot, player, true)
	ok = _check(spect.call("is_active"), "kill signal starts it") and ok
	player.respawned.emit()
	ok = _check(not spect.call("is_active") and pcam.current and finished[0] == 2, "respawn stops it") and ok
	# Someone else dying, a null killer and a self kill do nothing.
	ev.died.emit(bot, player)
	ev.died.emit(player, null)
	ev.kill.emit(player, player, false)
	ok = _check(not spect.call("is_active") and pcam.current, "ignored deaths") and ok
	# The killer leaving the tree stops it.
	ev.died.emit(player, bot)
	bot.queue_free()
	await process_frame
	spect.call("step", 0.016)
	ok = _check(not spect.call("is_active") and pcam.current, "killer freed") and ok
	# Restores a camera that was not current as not current.
	pcam.current = false
	var other := Camera3D.new()
	root.add_child(other)
	other.current = true
	var k2 := Killer3D.new()
	root.add_child(k2)
	ok = _check(spect.call("start", k2) and cam.current, "direct start") and ok
	spect.call("stop")
	ok = _check(other.current and not pcam.current, "restores the camera that was current") and ok
	spect.call("stop")
	ok = _check(finished[0] == 4, "stop twice emits once") and ok
	ok = _check(spect.call("start", null) == false, "null killer") and ok
	print("PASS test_spectator_cam" if ok else "FAIL test_spectator_cam")
	quit(0 if ok else 1)
