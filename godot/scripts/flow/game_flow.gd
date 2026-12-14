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
const MAIN_PATH := "res://scripts/main.gd"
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


func _init() -> void:
	name = "GameFlow"
	add_to_group("game_flow")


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


## Tablet actions from the ready room or the in game tablet. Play, quit, leave_match and resume are handled by the
## play flow (c54) below.
func _on_action(action_id: String, args: Dictionary = {}) -> void:
	handle_action(action_id, args)


func handle_action(_action_id: String, _args: Dictionary = {}) -> void:
	pass
