extends Node
## KINETIC game flow (rerouted jobs c53 and c54, inbox M13 and M14). Joins group "game_flow".
## States: BOOT, READY_ROOM, LOADING_HUB, HUB, MATCH. signal state_changed(old, new).
##
## boot(): with the skip flag (user arg --hub, a headless display, or the KINETIC_SKIP_MENU environment variable) the
## hub parts are built at once, exactly like main.gd does today; otherwise the ready room (flow/ready_room.gd) is built
## and shown, and the hub waits for Play.
## build_hub(): instances the PARTS list. The list has one home: main.gd's PARTS constant, read here (parts can be
## overridden for tests). Parts go under hub_root (the flow's parent by default), named like main.gd names them.
##
## Wiring (left to main.gd's owner, see docs/kb/questions/20261213-2324-duet-rerouted-shared-files.md): in main.gd
## _ready, after InputSetup.ensure(), when not GameFlow.should_skip_menu(): add a GameFlow node, call boot(false) and
## return before the PARTS loop. With the skip flag main.gd keeps building the parts itself.

const ReadyRoom = preload("res://scripts/flow/ready_room.gd")
const ScreenWipe = preload("res://scripts/flow/screen_wipe.gd")
const TabletRig = preload("res://scripts/tablet/tablet_rig.gd")
const TabletTuning = preload("res://scripts/tablet/tablet_tuning.gd")
const MAIN_PATH := "res://scripts/main.gd"
const SETTINGS_STORE_PATH := "res://scripts/tablet/settings_store.gd"
const PageRegistry = preload("res://scripts/tablet/page_registry.gd")
const SKIP_ENV := "KINETIC_SKIP_MENU"

const BOOT := "BOOT"
const READY_ROOM := "READY_ROOM"
const LOADING_HUB := "LOADING_HUB"
const HUB := "HUB"
const MATCH := "MATCH"

signal state_changed(old: String, new: String)

var state := BOOT
## Parts to build for the hub; empty means main.gd's PARTS.
var parts: Array = []
## Where hub parts go; null means this node's parent.
var hub_root: Node = null
var ready_room: Node3D = null
var hub_nodes: Array[Node] = []
## Play flow (c54). fast skips every wait (tests); quit_enabled false keeps "quit" from closing the game.
var fast := false
var quit_enabled := true
var wipe: CanvasLayer = null
var hub_rig: Node3D = null
var _busy := false


func _init() -> void:
	name = "GameFlow"
	add_to_group("game_flow")


func _ready() -> void:
	# --autoplay presses Play shortly after the ready room shows (handy for runs without a mouse).
	if OS.get_cmdline_user_args().has("--autoplay"):
		state_changed.connect(_autoplay)
	# --tablet-tour opens every page in the ready room for TOUR_FRAMES frames and prints TABLET TOUR OK (c56).
	if OS.get_cmdline_user_args().has("--tablet-tour"):
		state_changed.connect(_tour_on_ready_room)


## True when the menu is skipped: --hub in the user args, a headless display, or KINETIC_SKIP_MENU set (not "0").
static func should_skip_menu(args: PackedStringArray = OS.get_cmdline_user_args(), display: String = "",
		env_value: String = "") -> bool:
	if args.has("--hub"):
		return true
	var disp := display if display != "" else DisplayServer.get_name()
	if disp == "headless":
		return true
	var env := env_value if env_value != "" else OS.get_environment(SKIP_ENV)
	return env != "" and env != "0"


## main.gd's PARTS list (the single place it lives).
static func main_parts() -> Array:
	if not ResourceLoader.exists(MAIN_PATH):
		return []
	var s: Variant = load(MAIN_PATH)
	if s is Script:
		var c: Dictionary = (s as Script).get_script_constant_map()
		if c.has("PARTS"):
			return (c["PARTS"] as Array).duplicate()
	return []


func part_list() -> Array:
	return parts if not parts.is_empty() else main_parts()


func set_state(s: String) -> void:
	if s == state:
		return
	var old := state
	state = s
	state_changed.emit(old, s)


func boot(skip: bool = should_skip_menu()) -> void:
	apply_saved_settings()
	if skip:
		set_state(LOADING_HUB)
		build_hub()
		set_state(HUB)
	else:
		enter_ready_room()


## Builds and shows the ready room (frees any previous one).
func enter_ready_room() -> Node3D:
	if ready_room != null and is_instance_valid(ready_room):
		ready_room.queue_free()
	ready_room = ReadyRoom.new()
	_root().add_child(ready_room)
	if ready_room.has_signal("action_requested"):
		ready_room.connect("action_requested", _on_action)
	set_state(READY_ROOM)
	return ready_room


func free_ready_room() -> void:
	if ready_room != null and is_instance_valid(ready_room):
		ready_room.get_parent().remove_child(ready_room)
		ready_room.queue_free()
	ready_room = null


## Instances every part (skips missing files), like main.gd. Returns the nodes made. Does nothing if already built.
func build_hub() -> Array[Node]:
	if not hub_nodes.is_empty():
		return hub_nodes
	for path in part_list():
		var n := _make_part(str(path))
		if n != null:
			_root().add_child(n)
			hub_nodes.append(n)
	return hub_nodes


func _make_part(path: String) -> Node:
	if not ResourceLoader.exists(path):
		return null
	var script: Variant = load(path)
	if not (script is Script) or not (script as Script).can_instantiate():
		push_error("KINETIC: failed to load part " + path)
		return null
	var inst: Variant = (script as Script).new()
	if not (inst is Node):
		return null
	var node := inst as Node
	node.name = path.get_file().get_basename().to_pascal_case()
	return node


func hub_built() -> bool:
	return not hub_nodes.is_empty()


func _root() -> Node:
	if hub_root != null and is_instance_valid(hub_root):
		return hub_root
	return get_parent() if get_parent() != null else self


## Tablet actions from the ready room or the in game tablet: play, quit, leave_match and resume (c54).
func _on_action(action_id: String, args: Dictionary = {}) -> void:
	handle_action(action_id, args)


func handle_action(action_id: String, _args: Dictionary = {}) -> void:
	match action_id:
		"play":
			await play()
		"quit":
			await quit_game()
		"leave_match":
			await leave_match()
		"resume":
			for r in get_tree().get_nodes_in_group("tablet_rig"):
				if r.has_method("lower"):
					r.call("lower")


func is_busy() -> bool:
	return _busy


func ensure_wipe() -> CanvasLayer:
	if wipe == null or not is_instance_valid(wipe):
		wipe = ScreenWipe.new()
		add_child(wipe)
	return wipe


## Ready room to hub: lower the tablet, flash the screen, wipe to black, free the room, build the hub over a few
## frames behind a LINKING bar, capture the mouse, give the player a lowered tablet rig, fade in.
func play() -> void:
	if _busy or state != READY_ROOM:
		return
	_busy = true
	var w := ensure_wipe()
	var rig: Node = ready_room.get("rig") if ready_room != null and is_instance_valid(ready_room) else null
	var dev: Node = rig.get("device") if rig != null else null
	if dev != null and dev.has_method("set_active"):
		dev.call("set_active", false)
	if rig != null and rig.has_method("force_lower"):
		rig.call("force_lower")
		if not fast and float(rig.call("progress")) > 0.0:
			await rig.lower_finished
	if dev != null and is_instance_valid(dev) and dev.has_method("set_flash"):
		dev.call("set_flash", 1.0)
		await _wait(TabletTuning.PLAY_FLASH_TIME)
	await w.flash_to_black(0.0 if fast else TabletTuning.PLAY_WIPE_OUT)
	set_state(LOADING_HUB)
	free_ready_room()
	w.show_linking(true)
	var list := part_list()
	var done := 0
	for path in list:
		var n := _make_part(str(path))
		if n != null:
			_root().add_child(n)
			hub_nodes.append(n)
		done += 1
		w.set_progress(float(done) / float(maxi(list.size(), 1)))
		if not fast and done % TabletTuning.PLAY_PARTS_PER_FRAME == 0:
			await get_tree().process_frame
	w.show_linking(false)
	if DisplayServer.get_name() != "headless":
		QuietMode.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	_attach_hub_rig()
	set_state(HUB)
	await w.fade_in(0.0 if fast else TabletTuning.PLAY_WIPE_IN)
	_busy = false


## Hub or match back to the ready room: fade out, take every hub node (and the hub rig) out of the tree, ask any
## group "match_reset" node to reset, rebuild the ready room, fade in.
func leave_match() -> void:
	if _busy or (state != HUB and state != MATCH):
		return
	_busy = true
	var w := ensure_wipe()
	await w.flash_to_black(0.0 if fast else TabletTuning.PLAY_WIPE_OUT)
	if hub_rig != null and is_instance_valid(hub_rig):
		if hub_rig.get_parent() != null:
			hub_rig.get_parent().remove_child(hub_rig)
		hub_rig.queue_free()
	hub_rig = null
	for n in hub_nodes:
		if is_instance_valid(n):
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.queue_free()
	hub_nodes.clear()
	for r in get_tree().get_nodes_in_group("match_reset"):
		if r.has_method("reset_match"):
			r.call("reset_match")
	enter_ready_room()
	await w.fade_in(0.0 if fast else TabletTuning.PLAY_WIPE_IN)
	_busy = false


func quit_game() -> void:
	var w := ensure_wipe()
	await w.flash_to_black(0.0 if fast else TabletTuning.PLAY_WIPE_OUT)
	if quit_enabled:
		get_tree().quit()


## A lowered tablet rig on the player's camera (when there is one, no hub rig yet and no in game tablet part, c55).
func _attach_hub_rig() -> void:
	if hub_rig != null and is_instance_valid(hub_rig):
		return
	if get_tree().get_first_node_in_group("tablet_ingame") != null:
		return
	var cam := get_tree().get_first_node_in_group("player_camera") as Camera3D
	if cam == null:
		return
	hub_rig = TabletRig.new()
	hub_rig.name = "HubTabletRig"
	_root().add_child(hub_rig)
	hub_rig.call("attach_to_camera", cam)
	hub_rig.call("set_raised_instant", false)


func _wait(seconds: float) -> void:
	if fast or seconds <= 0.0:
		return
	await get_tree().create_timer(seconds).timeout


func _autoplay(_old: String, new: String) -> void:
	if new == READY_ROOM:
		state_changed.disconnect(_autoplay)
		await _wait(TabletTuning.AUTOPLAY_DELAY)
		await play()


## Applies saved settings at launch, before the ready room: settings_store.gd apply_all(tree) when it exists (c56).
func apply_saved_settings() -> bool:
	if not ResourceLoader.exists(SETTINGS_STORE_PATH) or not is_inside_tree():
		return false
	var s: Variant = load(SETTINGS_STORE_PATH)
	if not (s is Script):
		return false
	for m in (s as Script).get_script_method_list():
		if str(m["name"]) == "apply_all":
			(s as Script).call("apply_all", get_tree())
			return true
	return false


## Opens every registered page on the ready room tablet in turn, frames frames each (0 means no waiting, for tests).
## Prints TABLET TOUR OK and returns the ids shown.
func tablet_tour(frames: int = TabletTuning.TOUR_FRAMES) -> Array[String]:
	var shown: Array[String] = []
	if ready_room == null or not is_instance_valid(ready_room):
		return shown
	var ui: Control = ready_room.get("ui")
	if ui == null:
		return shown
	for id in PageRegistry.available():
		ui.call("reset_to", id)
		shown.append(id)
		for i in frames:
			await get_tree().process_frame
	ui.call("reset_to", "main_menu")
	print("TABLET TOUR OK (%d pages)" % shown.size())
	return shown


func _tour_on_ready_room(_old: String, new: String) -> void:
	if new == READY_ROOM:
		state_changed.disconnect(_tour_on_ready_room)
		await tablet_tour()
