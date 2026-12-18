extends Node
## KINETIC tablet messages feed (rerouted job c56, inbox M16). Joins group "tablet_messages_feed".
## Listens to every group "game_events" emitter with a kill(killer, victim, headshot) or died(...) signal and passes
## each one to the tablet MESSAGES page: add_message(sender, text, kind) on every group "tablet_messages" node. The
## page is made on first visit, so the feed keeps the last BACKLOG lines and replays them to a page when it appears.
## kill_feed.gd is not edited. Wiring: PARTS entry "res://scripts/tablet/tablet_messages_feed.gd".

const BACKLOG := 30
const SENDER := "KILL FEED"

var lines: Array[Dictionary] = []
var _watched: Dictionary = {}


func _init() -> void:
	name = "TabletMessagesFeed"
	add_to_group("tablet_messages_feed")


func _ready() -> void:
	scan()
	get_tree().node_added.connect(_on_node_added)


func scan() -> void:
	if not is_inside_tree():
		return
	for e in get_tree().get_nodes_in_group("game_events"):
		watch(e)


func watch(e: Node) -> void:
	if e == self or _watched.has(e):
		return
	_watched[e] = true
	if e.has_signal("kill") and not e.is_connected("kill", _on_kill):
		e.connect("kill", _on_kill)
	elif e.has_signal("died") and not e.is_connected("died", _on_died):
		e.connect("died", _on_died)


func _on_node_added(n: Node) -> void:
	# Groups are often joined in _init (emitters) or _ready (pages), so look once the node is ready.
	_check_later.call_deferred(n)


func _check_later(n: Node) -> void:
	if not is_instance_valid(n):
		return
	if n.is_in_group("game_events"):
		watch(n)
	if n.is_in_group("tablet_messages"):
		replay(n)


static func name_of(n: Variant) -> String:
	if n == null or not (n is Node) or not is_instance_valid(n):
		return "YOU"
	return str((n as Node).name).to_upper()


func _on_kill(killer: Variant, victim: Variant, headshot: bool = false) -> void:
	post(name_of(killer) + " ELIMINATED " + name_of(victim) + (" (HEADSHOT)" if headshot else ""), "kill")


func _on_died(a: Variant = null, _b: Variant = null) -> void:
	post(name_of(a) + " WENT DOWN", "kill")


## Adds a line, keeps the backlog short and sends it to every open messages page.
func post(text: String, kind: String = "info") -> void:
	var line := {"sender": SENDER, "text": text, "kind": kind}
	lines.append(line)
	while lines.size() > BACKLOG:
		lines.pop_front()
	for p in get_tree().get_nodes_in_group("tablet_messages"):
		_send(p, line)


func replay(page: Node) -> void:
	for line in lines:
		_send(page, line)


static func _send(page: Node, line: Dictionary) -> void:
	if page.has_method("add_message"):
		page.call("add_message", str(line["sender"]), str(line["text"]), str(line["kind"]))
