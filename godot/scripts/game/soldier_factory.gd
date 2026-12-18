extends Node
## KINETIC soldier factory (D26): builds third person soldiers for bots and remote players.
## Group "soldier_factory". build_soldier(team) -> Node3D whose result has set_anim_state(state: Dictionary) taking the
## player anim state contract (player get_anim_state(), docs/kb/05-decisions.md). The soldier sits on visual layer 20
## (third person body, see the body layer decision), carries the realistic SoldierBody with its armor kit, an
## AnimController (clips plus state machine), the parkour layer (game/anim_parkour.gd) and the upper body aim layer
## (game/anim_aim.gd). Callers that have a CharacterBody3D can use attach_to(node, team) instead: the soldier then
## follows that node's get_anim_state() every frame (or anim_state meta), and uses node.attach_body(body, false) when
## the node has it. Nothing here needs other systems; a third person weapon is added only when game/weapon_models.gd
## exists (D31) and offers attach_to_hand.

const SoldierBody = preload("res://scripts/game/soldier_body.gd")
const AnimController = preload("res://scripts/game/anim_controller.gd")
const AnimAim = preload("res://scripts/game/anim_aim.gd")
const AnimTuning = preload("res://scripts/game/anim_tuning.gd")
const SoldierTeamFx = preload("res://scripts/game/soldier_team_fx.gd")
const WEAPON_MODELS := "res://scripts/game/weapon_models.gd"

signal soldier_built(soldier: Node3D, team: String)

## Weapon id given to every soldier when weapon_models exists ("" for none).
@export var default_weapon := "carbine"

var built := 0
var _weapon_script: Script = null
var _weapon_checked := false


func _init() -> void:
	name = "SoldierFactory"
	add_to_group("soldier_factory")


## Builds one third person soldier. armor maps slot to id (helmet, torso, arms, legs; "none" takes a slot off) and
## overrides the default kit. The result is not in the tree yet: add it where it should stand.
func build_soldier(team: String, armor: Dictionary = {}) -> Node3D:
	var body: Node3D = SoldierBody.new()
	body.name = "Soldier"
	body.set("team", team)
	for slot in armor:
		body.call("set_armor", str(slot), str(armor[slot]))
	var controller: AnimationTree = AnimController.new()
	body.add_child(controller)
	controller.call("add_procedural_layer")
	var sk := body.get_node_or_null("Skeleton3D") as Skeleton3D
	if sk != null:
		var aim: Node = AnimAim.new()
		aim.set("controller", controller)
		sk.add_child(aim)
	# Armor added above ends up on the third person layer too.
	body.call("set_visual_layer", AnimTuning.BODY_LAYER_THIRD_PERSON)
	# After the layer, so weapon_models.gd copies the soldier's layer onto the weapon.
	_add_weapon(body, default_weapon)
	# D35: team glow, hit flash, death dim and fade, nearest six team lights.
	var fx: Node3D = SoldierTeamFx.new()
	fx.set("team", team)
	body.add_child(fx)
	body.set_meta("team_fx", fx)
	body.set_meta("third_person", true)
	built += 1
	soldier_built.emit(body, team)
	return body


## Builds a soldier for a CharacterBody3D (a bot or a remote player) and makes it follow that node. Team comes from the
## node's "team" meta or the team_manager when team is "". Returns the soldier.
func attach_to(node: Node3D, team: String = "", armor: Dictionary = {}) -> Node3D:
	if team == "":
		team = _team_of(node)
	var body := build_soldier(team, armor)
	if node.has_method("attach_body"):
		node.call("attach_body", body, false)
	if body.get_parent() == null:
		node.add_child(body)
	var c := controller_of(body)
	if c != null:
		c.call("follow", node)
	node.set_meta("soldier", body)
	return body


## The AnimController of a soldier this factory built.
static func controller_of(soldier: Node) -> AnimationTree:
	if soldier == null:
		return null
	for c in soldier.get_children():
		if c is AnimationTree and c.has_method("follow"):
			return c as AnimationTree
	return null


## The aim layer of a soldier this factory built.
static func aim_of(soldier: Node) -> Node:
	var sk := soldier.get_node_or_null("Skeleton3D") if soldier != null else null
	if sk == null:
		return null
	for c in sk.get_children():
		if c.is_in_group("anim_aim"):
			return c
	return null


func get_stats() -> Dictionary:
	return {"built": built, "weapon_models": _weapons() != null}


func _team_of(node: Node) -> String:
	if node.has_meta("team"):
		return str(node.get_meta("team"))
	if node.is_inside_tree():
		var tm := node.get_tree().get_first_node_in_group("team_manager")
		if tm != null and tm.has_method("team_of"):
			return str(tm.call("team_of", node))
	return ""


func _weapons() -> Script:
	if not _weapon_checked:
		_weapon_checked = true
		if ResourceLoader.exists(WEAPON_MODELS):
			_weapon_script = load(WEAPON_MODELS) as Script
	return _weapon_script


func _add_weapon(body: Node3D, id: String) -> void:
	var s := _weapons()
	if id == "" or s == null:
		return
	var wm: Object = s.new()
	if wm.has_method("attach_to_hand"):
		wm.call("attach_to_hand", body, id)
	if wm is RefCounted:
		return
	if wm is Node and (wm as Node).get_parent() == null:
		(wm as Node).free()
