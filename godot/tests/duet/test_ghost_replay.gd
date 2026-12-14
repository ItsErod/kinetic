extends SceneTree
## Headless self test for scripts/game/ghost_replay.gd. Writes user://ghosts/duet_test_ghost.json and removes it.
## Run: godot --headless --path godot -s res://tests/duet/test_ghost_replay.gd (exits 0 on pass).

const GhostReplay = preload("res://scripts/game/ghost_replay.gd")
const NAME := "duet_test_ghost"

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _cleanup() -> void:
	var p := ProjectSettings.globalize_path("user://ghosts/%s.json" % NAME)
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(p)
	var bad := ProjectSettings.globalize_path("user://ghosts/duet_bad.json")
	if FileAccess.file_exists(bad):
		DirAccess.remove_absolute(bad)


func _initialize() -> void:
	_cleanup()
	var bus := _Bus.new()
	bus.add_to_group("game_events")
	root.add_child(bus)
	var player := CharacterBody3D.new()
	player.add_to_group("player")
	root.add_child(player)
	var gr: GhostReplay = GhostReplay.new()
	root.add_child(gr)
	await process_frame
	check(gr.is_in_group("ghost_replay"), "joins group ghost_replay")
	check(not gr.play(), "cannot play with no frames")

	# Record 2 seconds of movement through game_events.
	bus.run_started.emit()
	check(gr.recording and gr.frames.size() == 1, "run_started begins recording with a first frame")
	var t := 0.0
	for i in 120:
		t += 1.0 / 60.0
		player.global_position = Vector3(t * 5.0, 0.0, 0.0)
		player.rotation.y = t
		gr.tick(1.0 / 60.0)
	bus.run_finished.emit(2000)
	check(not gr.recording, "run_finished stops recording")
	check(gr.frames.size() == 41, "20 Hz over 2 s gives 41 frames, got %d" % gr.frames.size())
	check(absf(gr.duration() - 2.0) < 0.001, "duration 2 s")

	# Interpolation.
	var mid := gr.sample_at(0.025)
	var f0 := gr.frames[0].origin.x
	var f1 := gr.frames[1].origin.x
	check(absf(mid.origin.x - (f0 + f1) * 0.5) < 0.001, "sample_at lerps between frames")
	check(gr.sample_at(99.0).origin.is_equal_approx(gr.frames.back().origin), "sample_at clamps past the end")

	# Save, clear, load.
	check(gr.save_ghost(NAME, {"map": "range", "time_ms": 2000}), "save ghost")
	var saved := gr.frames.duplicate()
	gr.frames.clear()
	check(gr.load_ghost(NAME), "load ghost")
	check(gr.frames.size() == saved.size(), "same frame count after load")
	check(gr.frames[20].origin.distance_to(saved[20].origin) < 0.001, "positions survive save and load")
	var ya: float = gr.frames[20].basis.get_euler().y
	var yb: float = saved[20].basis.get_euler().y
	check(absf(ya - yb) < 0.001, "rotation survives save and load")
	check(not gr.load_ghost("does_not_exist"), "missing ghost returns false")
	var f := FileAccess.open("user://ghosts/duet_bad.json", FileAccess.WRITE)
	f.store_string('{"version": 1, "frames": [[1, 2, 3]]}')
	f.close()
	check(not gr.load_ghost("duet_bad"), "broken ghost rejected")
	check(gr.frames.size() == saved.size(), "frames kept after a failed load")

	# Playback.
	var finished := [0]
	gr.playback_finished.connect(func() -> void: finished[0] += 1)
	check(gr.play(), "play")
	var ghost := gr.ghost_node()
	check(ghost != null and ghost.visible, "ghost mesh shown")
	var mat: StandardMaterial3D = (ghost.mesh as CapsuleMesh).material
	check(mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and mat.albedo_color.a < 1.0, "ghost is translucent")
	gr.tick(1.0)
	var expect := gr.sample_at(1.0).origin + Vector3(0, gr.ghost_height * 0.5, 0)
	check(ghost.global_position.distance_to(expect) < 0.01, "ghost follows the recording")
	gr.tick(1.5)
	check(not gr.playing and finished[0] == 1, "playback finishes at the end")
	check(not ghost.visible, "ghost hidden after playback")

	gr.loop_playback = true
	gr.play(1.9)
	gr.tick(0.5)
	check(gr.playing, "looping playback keeps going")
	gr.stop_playback()

	# A game_events node added later is picked up.
	var late := _LateBus.new()
	root.add_child(late)
	await process_frame
	late.run_started.emit()
	check(gr.recording, "late game_events node connected")
	gr.stop_recording()

	# Recording a target that disappears stops cleanly.
	var runner := Node3D.new()
	root.add_child(runner)
	gr.set_target(runner)
	gr.start_recording()
	runner.free()
	player.remove_from_group("player")
	gr.tick(0.1)
	check(not gr.recording, "recording stops when the target is gone")
	check(not gr.start_recording(), "no target, no recording")

	_cleanup()
	if failures == 0:
		print("TEST OK ghost_replay")
		quit(0)
	else:
		print("TEST FAIL ghost_replay: %d" % failures)
		quit(1)


class _Bus:
	extends Node
	signal run_started()
	signal run_finished(time_ms: int)


class _LateBus:
	extends Node
	signal run_started()

	func _ready() -> void:
		add_to_group("game_events")
