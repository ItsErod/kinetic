extends Node
## KINETIC team manager: assigns members to "red" or "blue", keeps the teams balanced and owns the team colors.
## Wiring: autoload named TeamManager, or add as a child of main. It joins group "team_manager" either way.
## Other scripts find it with get_tree().get_first_node_in_group("team_manager").
##
## A member is any Node (the player is the CharacterBody3D in group "player", bots work the same way).
## On assignment the member gets meta "team" set to its team and joins group "team_red" or "team_blue",
## so other systems can read a team without knowing this script exists.

signal team_changed(member: Node, old_team: String, new_team: String)
signal teams_rebalanced(moved: Array)

const RED := "red"
const BLUE := "blue"
const TEAMS: Array[String] = [RED, BLUE]
const COLOR_RED := Color("#ff2a3a")
const COLOR_BLUE := Color("#2a7bff")
const GROUP_PREFIX := "team_"

## Rebalance automatically whenever a member leaves or is removed.
@export var auto_balance := true
## Largest allowed size difference between the teams before a rebalance moves someone.
@export_range(1, 8) var max_imbalance := 1
## When true the node in group "player" is only moved by a rebalance if nobody else can be.
@export var protect_player := true

# member instance id -> team string, plus join order so the newest joiner moves first.
var _team_of: Dictionary = {}
var _members: Dictionary = {}
var _join_order: Array[int] = []
var _exit_cbs: Dictionary = {}


func _init() -> void:
	add_to_group("team_manager")


static func is_valid_team(team: String) -> bool:
	return team == RED or team == BLUE


static func other_team(team: String) -> String:
	if team == RED:
		return BLUE
	if team == BLUE:
		return RED
	return ""


static func color_for(team: String) -> Color:
	if team == RED:
		return COLOR_RED
	if team == BLUE:
		return COLOR_BLUE
	return Color.WHITE


## Adds a member. An empty or invalid team means "pick the smaller team" (red wins a tie); a member that
## already has a team keeps it in that case. Returns the team the member ended up on.
func assign(member: Node, team: String = "") -> String:
	if member == null:
		return ""
	var id := member.get_instance_id()
	var old: String = _team_of.get(id, "")
	if not is_valid_team(team):
		if old != "":
			return old
		team = smaller_team()
	if old == team:
		return team
	if old == "":
		_members[id] = member
		_join_order.append(id)
		var cb := _on_member_exiting.bind(id)
		_exit_cbs[id] = cb
		member.tree_exiting.connect(cb)
	_apply(member, old, team)
	return team


## Moves a member to the other team. Returns the new team, or "" when the member is unknown.
func switch_team(member: Node) -> String:
	var old := team_of(member)
	if old == "":
		return ""
	var new_team := other_team(old)
	_apply(member, old, new_team)
	return new_team


## Removes a member from its team. Triggers a rebalance when auto_balance is on.
func remove(member: Node) -> void:
	if member == null:
		return
	_forget(member.get_instance_id(), member)
	if auto_balance:
		rebalance()


func team_of(member: Node) -> String:
	if member == null:
		return ""
	return _team_of.get(member.get_instance_id(), "")


func members_of(team: String) -> Array[Node]:
	var out: Array[Node] = []
	for id in _join_order:
		if _team_of.get(id, "") == team:
			var m: Node = _members.get(id)
			if is_instance_valid(m):
				out.append(m)
	return out


func count(team: String) -> int:
	var n := 0
	for id in _team_of:
		if _team_of[id] == team:
			n += 1
	return n


func smaller_team() -> String:
	return BLUE if count(BLUE) < count(RED) else RED


func is_balanced() -> bool:
	return absi(count(RED) - count(BLUE)) <= max_imbalance


## Moves members from the bigger team to the smaller one until the gap is within max_imbalance.
## Newest joiners move first. Emits teams_rebalanced with the moved members when anyone moved.
func rebalance() -> Array[Node]:
	var moved: Array[Node] = []
	var guard := _join_order.size() + 1
	while not is_balanced() and guard > 0:
		guard -= 1
		var big := RED if count(RED) > count(BLUE) else BLUE
		var pick := _pick_to_move(big)
		if pick == null:
			break
		_apply(pick, big, other_team(big))
		moved.append(pick)
	if not moved.is_empty():
		teams_rebalanced.emit(moved)
	return moved


func clear() -> void:
	for id in _join_order.duplicate():
		_forget(id, _members.get(id))


func _pick_to_move(team: String) -> Node:
	var fallback: Node = null
	for i in range(_join_order.size() - 1, -1, -1):
		var id := _join_order[i]
		if _team_of.get(id, "") != team:
			continue
		var m: Node = _members.get(id)
		if not is_instance_valid(m):
			continue
		if protect_player and m.is_in_group("player"):
			if fallback == null:
				fallback = m
			continue
		return m
	return fallback


func _apply(member: Node, old: String, team: String) -> void:
	_team_of[member.get_instance_id()] = team
	if old != "" and member.is_in_group(GROUP_PREFIX + old):
		member.remove_from_group(GROUP_PREFIX + old)
	member.add_to_group(GROUP_PREFIX + team)
	member.set_meta("team", team)
	team_changed.emit(member, old, team)


func _forget(id: int, member: Variant) -> void:
	if not _team_of.has(id):
		return
	var old: String = _team_of[id]
	_team_of.erase(id)
	_members.erase(id)
	_join_order.erase(id)
	var cb: Variant = _exit_cbs.get(id)
	_exit_cbs.erase(id)
	if is_instance_valid(member):
		var node: Node = member
		if cb != null and node.tree_exiting.is_connected(cb):
			node.tree_exiting.disconnect(cb)
		if node.is_in_group(GROUP_PREFIX + old):
			node.remove_from_group(GROUP_PREFIX + old)
		if node.has_meta("team"):
			node.remove_meta("team")
		team_changed.emit(node, old, "")


func _on_member_exiting(id: int) -> void:
	if not _team_of.has(id):
		return
	_forget(id, _members.get(id))
	if auto_balance:
		rebalance()
