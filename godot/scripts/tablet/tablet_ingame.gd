extends Node
## KINETIC in game tablet (rerouted job c55, inbox M15). Joins group "tablet_ingame".
## In the hub and in matches the "tablet" action (Tab, gamepad Y or Back) raises a tablet rig on the player camera and
## shows TabletUI in "ingame" mode (MAP, OBJECTIVES, SCOREBOARD, LOADOUT, SETTINGS, MESSAGES, LOGS and MENU). Tab, Esc
## (TabletUI back at the root) or gamepad B lowers it. The game never pauses.
##
## While the tablet is up:
##   the OS cursor is visible, so player.gd's mouse look (it only turns while the mouse is captured) stops, and mouse
##   events go to the screen through the device's forward_mouse;
##   movement keys (MOVE_ACTIONS) are not forwarded to the screen, so walking, jumping, sprint, slide and wall run go on;
##   this node is in group "tablet_up", and every group "player" node gets meta tablet_up = true and
##   tablet_move_scale = TabletTuning.TABLET_MOVE_SCALE (0.5).
## Readers (one line each for the owners of player.gd and gun.gd, which this job does not edit):
##   TabletIngame.move_scale(get_tree())  -> 0.5 while up, else 1.0 (multiply the move speed)
##   TabletIngame.fire_blocked(get_tree()) -> true while up (skip firing and aiming)
## When it lowers the mouse is captured again (not when headless) and the metas go back to false and 1.0.
##
## Wiring: this file is the thin in game tablet. Until wrist_tablet.gd (godot-claude) is turned into it, both would
## answer Tab, so it is not in main.gd PARTS yet. The owner's swap is one line: wrist_tablet.gd becomes
## extends "res://scripts/tablet/tablet_ingame.gd". Only the first node in group "tablet_ingame" acts.
## Sounds: the first node in group "sfx" with play_ui(id) gets "tablet_raise", "tablet_lower" and "tablet_page".

const TabletRig = preload("res://scripts/tablet/tablet_rig.gd")
const TabletUI = preload("res://scripts/tablet/tablet_ui.gd")
const TabletTuning = preload("res://scripts/tablet/tablet_tuning.gd")
const ReadyRoom = preload("res://scripts/flow/ready_room.gd")
const TabletTeamTint = preload("res://scripts/tablet/tablet_team_tint.gd")

const MOVE_ACTIONS: PackedStringArray = ["move_forward", "move_back", "move_left", "move_right", "jump", "crouch",
		"walk", "sprint", "slide", "tablet", "fire", "aim", "reload"]

signal toggled(up: bool)

var camera: Camera3D = null
var rig: Node3D = null
var ui: Control = null
var up := false
## Set false in tests so the mouse mode is never touched.
var drive_mouse := true


func _init() -> void:
	name = "TabletIngame"
	add_to_group("tablet_ingame")


func _ready() -> void:
	TabletUI.ensure_input_actions()


## True for the node that answers Tab (the first in group tablet_ingame).
func is_primary() -> bool:
	return get_tree().get_first_node_in_group("tablet_ingame") == self


func _process(_delta: float) -> void:
	if rig == null:
		build()


## Builds the rig and the UI once a player camera exists. Returns true when ready.
func build() -> bool:
	if rig != null:
		return true
	if not is_inside_tree() or not is_primary():
		return false
	camera = get_tree().get_first_node_in_group("player_camera") as Camera3D
	if camera == null:
		return false
	rig = TabletRig.new()
	rig.name = "IngameTabletRig"
	add_child(rig)
	rig.call("attach_to_camera", camera)
	rig.call("set_raised_instant", false)
	var dev: Node = rig.get("device")
	dev.set("skip_actions", MOVE_ACTIONS)
	ui = TabletUI.new()
	ui.set("mode", "ingame")
	(dev.get("ui_root") as Control).add_child(ui)
	ReadyRoom.register_pages(ui)
	_reset_ui()
	ui.connect("close_requested", lower)
	ui.connect("action_requested", _on_action)
	add_child(TabletTeamTint.new())
	if ui.has_signal("page_changed"):
		ui.connect("page_changed", _on_page_changed)
	return true


func _reset_ui() -> void:
	ui.call("reset_to", "map")


func is_up() -> bool:
	return up


func toggle() -> void:
	if up:
		lower()
	else:
		raise()


func raise() -> void:
	if up or not build() or not _allowed():
		return
	up = true
	add_to_group("tablet_up")
	rig.call("raise")
	(rig.get("device") as Node).call("set_active", true)
	if drive_mouse and DisplayServer.get_name() != "headless":
		QuietMode.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_set_player_meta(true)
	_sfx("tablet_raise")
	toggled.emit(true)


func lower() -> void:
	if not up:
		return
	up = false
	remove_from_group("tablet_up")
	if rig != null and is_instance_valid(rig):
		rig.call("lower")
		(rig.get("device") as Node).call("set_active", false)
	if drive_mouse and DisplayServer.get_name() != "headless":
		QuietMode.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	_set_player_meta(false)
	_sfx("tablet_lower")
	toggled.emit(false)


## Not in the ready room (it has its own tablet) and not while the game flow is changing scenes.
func _allowed() -> bool:
	if get_tree().get_first_node_in_group("ready_room") != null:
		return false
	var flow := get_tree().get_first_node_in_group("game_flow")
	if flow != null and flow.has_method("is_busy") and bool(flow.call("is_busy")):
		return false
	return true


func _input(event: InputEvent) -> void:
	if not is_primary():
		return
	if event.is_action_pressed("tablet") and not event.is_echo():
		toggle()
		get_viewport().set_input_as_handled()
		return
	if up and event is InputEventMouse and rig != null:
		var dev: Node = rig.get("device")
		dev.call("forward_mouse", camera, event)
		get_viewport().set_input_as_handled()


func _set_player_meta(on: bool) -> void:
	for p in get_tree().get_nodes_in_group("player"):
		p.set_meta("tablet_up", on)
		p.set_meta("tablet_move_scale", TabletTuning.TABLET_MOVE_SCALE if on else 1.0)


## RESUME lowers here; PLAY, QUIT and LEAVE MATCH go to the game flow (group game_flow) when there is one.
func _on_action(action_id: String, args: Dictionary) -> void:
	if action_id == "resume":
		lower()
		return
	if action_id == "leave_match" or action_id == "quit":
		lower()
	var flow := get_tree().get_first_node_in_group("game_flow")
	if flow != null and flow.has_method("handle_action"):
		flow.call("handle_action", action_id, args)


func _on_page_changed(_id: String) -> void:
	if up:
		_sfx("tablet_page")


func _sfx(id: String) -> void:
	for n in get_tree().get_nodes_in_group("sfx"):
		if n.has_method("play_ui"):
			n.call("play_ui", id)
			return


func _exit_tree() -> void:
	if up:
		up = false
		_set_player_meta(false)


## Move speed scale for player.gd: TABLET_MOVE_SCALE while any in game tablet is up, else 1.0.
static func move_scale(tree: SceneTree) -> float:
	return TabletTuning.TABLET_MOVE_SCALE if not tree.get_nodes_in_group("tablet_up").is_empty() else 1.0


## True while any in game tablet is up (gun.gd skips firing and aiming).
static func fire_blocked(tree: SceneTree) -> bool:
	return not tree.get_nodes_in_group("tablet_up").is_empty()
