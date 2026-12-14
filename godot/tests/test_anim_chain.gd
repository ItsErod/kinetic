extends SceneTree
## Headless chain check for the animation wiring. Starts main.tscn with --bots=2, waits 300 frames, then checks
## that the player anim contract has every key and that a bot carries a third person soldier when the factory exists.
## Run: godot --headless --path godot --script res://tests/test_anim_chain.gd -- --bots=2
## (the bot count is also forced here when the user arg is missing). Prints ANIM CHAIN OK on success.

const CONTRACT_KEYS := [
	"speed", "vel_local", "wish_local", "on_floor", "crouched", "sprinting", "sliding", "wallrun_side",
	"mantling", "mantle_t", "vaulting", "air_time", "look_pitch", "turn_rate", "aiming", "aim_amount",
	"firing", "reloading", "inspecting", "health_ratio", "dead", "team",
]
const WAIT_FRAMES := 300

var frame := 0
var failures := 0
var started := false


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("ANIM CHAIN FAIL: " + what)


func _initialize() -> void:
	var packed = load("res://scenes/main.tscn")
	if packed == null:
		print("ANIM CHAIN FAIL: main.tscn did not load")
		quit(2)
		return
	root.add_child(packed.instantiate())


func _process(_delta: float) -> bool:
	frame += 1
	if frame == 5 and not started:
		started = true
		var bm := get_first_node_in_group("bot_manager")
		var has_arg := false
		for a in OS.get_cmdline_user_args():
			if str(a).begins_with("--bots="):
				has_arg = true
		if bm != null and bm.has_method("is_running") and not bool(bm.call("is_running")) and not has_arg:
			bm.call("start_match", 2)
	if frame >= WAIT_FRAMES:
		_verify()
		return true
	return false


func _verify() -> void:
	var player := get_first_node_in_group("player")
	check(player != null, "no node in group player")
	if player != null:
		check(player.has_method("get_anim_state"), "player has no get_anim_state")
		if player.has_method("get_anim_state"):
			var st: Dictionary = player.call("get_anim_state")
			for k in CONTRACT_KEYS:
				check(st.has(k), "anim state missing key " + k)

	var bm := get_first_node_in_group("bot_manager")
	check(bm != null, "no bot_manager")
	var bots: Array = []
	if bm != null and "bots" in bm:
		for b in bm.get("bots"):
			if is_instance_valid(b):
				bots.append(b)
	check(bots.size() > 0, "no bots spawned")
	if get_first_node_in_group("soldier_factory") != null and bots.size() > 0:
		var found := false
		for b in bots:
			for c in (b as Node).get_children():
				if c.is_in_group("soldier_bodies") or c.has_meta("third_person"):
					found = true
		check(found, "no bot has a third person soldier child")

	if failures == 0:
		print("ANIM CHAIN OK (bots: %d)" % bots.size())
	else:
		print("ANIM CHAIN FAILED: %d" % failures)
	quit(0 if failures == 0 else 1)
