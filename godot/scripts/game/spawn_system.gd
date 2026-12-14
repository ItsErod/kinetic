extends Node
## KINETIC spawn system: picks the safest spawn point for a team and gives fresh spawns short protection.
## Wiring: add as a child of main (or autoload named SpawnSystem). It joins group "spawn_system".
##
## Spawn points are any Node3D in group "spawn_red" or "spawn_blue". Combatants are read from groups
## "player", "team_red", "team_blue" and "combatants". A node's team is its meta "team", else a "team"
## property, else its team_red or team_blue group. Nodes with meta "dead" set to true are ignored.
## While protected a body has meta "spawn_protected" = true; damage code can also call damage_scale().
## If a node in group "game_events" has a signal "weapon_fired", the shooter loses protection when it fires.

signal spawned(body: Node3D, point: Node3D, team: String)
signal protection_started(body: Node3D, duration: float)
signal protection_ended(body: Node3D)

const COMBATANT_GROUPS: Array[String] = ["player", "team_red", "team_blue", "combatants"]

## Seconds of spawn protection after spawn().
@export var protection_time := 2.0
## A point with anyone standing closer than this counts as blocked and is only used if all are blocked.
@export var blocked_radius := 1.2
## Use the other team's points when a team has none of its own.
@export var fallback_to_any := true

var _protected: Dictionary = {}   # instance id -> seconds left
var _bodies: Dictionary = {}      # instance id -> body
var _last_used: Dictionary = {}   # spawn point instance id -> use counter
var _use_counter := 0


func _init() -> void:
	add_to_group("spawn_system")


func _ready() -> void:
	connect_game_events()
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)


func _physics_process(delta: float) -> void:
	tick(delta)


## Connects to "weapon_fired" on every node in group "game_events" that has it. Safe to call again.
func connect_game_events() -> void:
	if not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group("game_events"):
		if n.has_signal("weapon_fired") and not n.is_connected("weapon_fired", _on_weapon_fired):
			n.connect("weapon_fired", _on_weapon_fired)


static func team_of(node: Node) -> String:
	if node == null:
		return ""
	if node.has_meta("team"):
		return str(node.get_meta("team"))
	var t: Variant = node.get("team")
	if t is String or t is StringName:
		return str(t)
	if node.is_in_group("team_red"):
		return "red"
	if node.is_in_group("team_blue"):
		return "blue"
	return ""


func spawn_points(team: String) -> Array[Node3D]:
	var out: Array[Node3D] = []
	if not is_inside_tree():
		return out
	for n in get_tree().get_nodes_in_group("spawn_" + team):
		if n is Node3D and n.is_inside_tree():
			out.append(n)
	return out


## Living combatants that are not on the given team. Combatants with no team count as enemies of everyone.
func enemies_of(team: String, exclude: Node = null) -> Array[Node3D]:
	var out: Array[Node3D] = []
	if not is_inside_tree():
		return out
	var seen := {}
	for g in COMBATANT_GROUPS:
		for n in get_tree().get_nodes_in_group(g):
			if n == exclude or not (n is Node3D) or not n.is_inside_tree() or seen.has(n):
				continue
			seen[n] = true
			if n.get_meta("dead", false):
				continue
			var t := team_of(n)
			if t != team or t == "":
				out.append(n)
	return out


## Returns the spawn point farthest from the nearest enemy, or null when no point exists.
func pick_spawn(team: String, exclude: Node = null) -> Node3D:
	var points := spawn_points(team)
	if points.is_empty() and fallback_to_any:
		for t in ["red", "blue"]:
			if t != team:
				points.append_array(spawn_points(t))
	if points.is_empty():
		return null
	var enemies := enemies_of(team, exclude)
	var everyone := _all_combatants(exclude)
	var best: Node3D = null
	var best_key := []
	for p in points:
		var blocked := 0
		for c in everyone:
			if c.global_position.distance_to(p.global_position) < blocked_radius:
				blocked = 1
				break
		var nearest := INF
		for e in enemies:
			nearest = minf(nearest, e.global_position.distance_to(p.global_position))
		# Lower key wins: unblocked first, then farthest from enemies, then least recently used.
		var key := [blocked, -nearest if nearest != INF else 0.0, _last_used.get(p.get_instance_id(), -1)]
		if best == null or _key_less(key, best_key):
			best = p
			best_key = key
	return best


## Moves the body to the best spawn for its team, zeroes its velocity and starts protection.
## Returns the spawn point used, or null when there was nowhere to spawn.
func spawn(body: Node3D, team: String = "") -> Node3D:
	if body == null:
		return null
	if team == "":
		team = team_of(body)
	var point := pick_spawn(team, body)
	if point == null:
		return null
	_use_counter += 1
	_last_used[point.get_instance_id()] = _use_counter
	var yaw := point.global_rotation.y
	var xf := Transform3D(Basis(Vector3.UP, yaw), point.global_position)
	if body.is_inside_tree():
		body.global_transform = xf
	else:
		body.transform = xf
	if body is CharacterBody3D:
		(body as CharacterBody3D).velocity = Vector3.ZERO
	elif body is RigidBody3D:
		(body as RigidBody3D).linear_velocity = Vector3.ZERO
	if body.has_meta("dead"):
		body.set_meta("dead", false)
	spawned.emit(body, point, team)
	start_protection(body, protection_time)
	return point


func start_protection(body: Node3D, duration: float) -> void:
	if body == null or duration <= 0.0:
		return
	var id := body.get_instance_id()
	_protected[id] = duration
	_bodies[id] = body
	body.set_meta("spawn_protected", true)
	protection_started.emit(body, duration)


func end_protection(body: Node) -> void:
	if body == null:
		return
	var id := body.get_instance_id()
	if not _protected.has(id):
		return
	_protected.erase(id)
	_bodies.erase(id)
	if is_instance_valid(body):
		body.set_meta("spawn_protected", false)
		protection_ended.emit(body)


func is_protected(body: Node) -> bool:
	return body != null and _protected.has(body.get_instance_id())


## 0.0 while the body is protected, 1.0 otherwise. Multiply incoming damage by it.
func damage_scale(body: Node) -> float:
	return 0.0 if is_protected(body) else 1.0


func time_left(body: Node) -> float:
	if body == null:
		return 0.0
	return _protected.get(body.get_instance_id(), 0.0)


## Advances protection timers. Called from _physics_process, public so tests can drive it.
func tick(delta: float) -> void:
	for id in _protected.keys():
		var body: Variant = _bodies.get(id)
		if not is_instance_valid(body):
			_protected.erase(id)
			_bodies.erase(id)
			continue
		var left: float = _protected[id] - delta
		if left <= 0.0:
			end_protection(body)
		else:
			_protected[id] = left


func _all_combatants(exclude: Node) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var seen := {}
	for g in COMBATANT_GROUPS:
		for n in get_tree().get_nodes_in_group(g):
			if n != exclude and n is Node3D and n.is_inside_tree() and not seen.has(n):
				seen[n] = true
				if not n.get_meta("dead", false):
					out.append(n)
	return out


static func _key_less(a: Array, b: Array) -> bool:
	for i in a.size():
		if a[i] < b[i]:
			return true
		if a[i] > b[i]:
			return false
	return false


func _on_weapon_fired(shooter: Variant = null, _a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
	if shooter is Node:
		end_protection(shooter)


func _on_node_added(n: Node) -> void:
	# A game_events node may join its group in _ready, so check once it is ready.
	if n.is_node_ready():
		_check_new_node(n)
	else:
		n.ready.connect(_check_new_node.bind(n), CONNECT_ONE_SHOT)


func _check_new_node(n: Node) -> void:
	if is_instance_valid(n) and n.is_in_group("game_events"):
		connect_game_events()
