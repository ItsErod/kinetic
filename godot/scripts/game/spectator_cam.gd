extends Node3D
## KINETIC killer follow camera (D36). When the player dies, a Camera3D follows the killer's third person soldier
## over the shoulder for SPECT_TIME seconds with a spring, shows the killer's callsign in a Label3D above them, then
## hands back to the camera that was current before (its Camera3D.current is stored and restored).
## Wiring: PARTS entry "res://scripts/game/spectator_cam.gd". Group "spectator_cam".
## Listens to group "game_events" for died(runner, killer) and kill(killer, victim, headshot); when the runner or
## victim is the node in group "player" (or inside it) and the killer is a Node3D, start(killer) runs.
## The player's own respawned or spawned signal stops it early.
## API: start(killer), stop(), is_active(), signal finished.

signal finished

## Tuning (kept local: anim_tuning.gd has no SPECT_* entries).
const SPECT_TIME := 4.0
const SPECT_FOV := 70.0
const SPECT_OFFSET := Vector3(0.7, 2.0, 3.2)
const SPECT_LOOK_HEIGHT := 1.5
const SPECT_LOOK_AHEAD := 2.0
## Stiffness of the critically damped follow spring. 120 keeps the lag behind a 3 m/s runner near 0.55 m (D36 tuning).
const SPECT_SPRING := 120.0
const SPECT_LABEL_HEIGHT := 2.3
const SPECT_LABEL_SIZE := 48
const SPECT_LABEL_PIXEL := 0.005
const SPECT_HOOK_INTERVAL := 1.0

var camera: Camera3D
var label: Label3D
var target: Node3D
var enabled := true

var _active := false
var _left := 0.0
var _vel := Vector3.ZERO
var _prev: Camera3D
var _prev_current := false
var _hook_clock := 0.0
var _hooked: Dictionary = {}


func _init() -> void:
	name = "SpectatorCam"
	add_to_group("spectator_cam")
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = SPECT_FOV
	camera.current = false
	add_child(camera)
	label = Label3D.new()
	label.name = "Callsign"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = false
	label.font_size = SPECT_LABEL_SIZE
	label.pixel_size = SPECT_LABEL_PIXEL
	label.outline_size = 8
	label.visible = false
	add_child(label)


func _ready() -> void:
	top_level = true
	_hook()


func _process(delta: float) -> void:
	_hook_clock -= delta
	if _hook_clock <= 0.0:
		_hook_clock = SPECT_HOOK_INTERVAL
		_hook()
	step(delta)


func is_active() -> bool:
	return _active


## The node to follow for a killer: its third person soldier (meta "soldier") when it has one, else itself.
static func follow_node(killer: Node3D) -> Node3D:
	if killer != null and killer.has_meta("soldier"):
		var s: Variant = killer.get_meta("soldier")
		if s is Node3D and is_instance_valid(s):
			return s
	return killer


## The name shown above the killer: its callsign property, else meta "callsign", else its node name.
static func callsign_of(killer: Node) -> String:
	if killer == null:
		return ""
	var c: Variant = killer.get("callsign")
	if c != null and str(c) != "":
		return str(c)
	if killer.has_meta("callsign") and str(killer.get_meta("callsign")) != "":
		return str(killer.get_meta("callsign"))
	return str(killer.name)


## Where the camera wants to be and look, from the killer's transform.
static func desired_pose(t: Transform3D) -> Array[Vector3]:
	var pos: Vector3 = t * SPECT_OFFSET
	var fwd := -t.basis.z.normalized()
	var look := t.origin + Vector3.UP * SPECT_LOOK_HEIGHT + fwd * SPECT_LOOK_AHEAD
	return [pos, look]


## Starts following the killer. Returns false (and changes nothing) for a missing killer or while disabled.
func start(killer: Node3D) -> bool:
	if not enabled or killer == null or not is_instance_valid(killer) or not killer.is_inside_tree() or not is_inside_tree():
		return false
	if not _active:
		_prev = get_viewport().get_camera_3d()
		_prev_current = _prev != null and _prev.current
		if _prev == camera:
			_prev = null
			_prev_current = false
	target = follow_node(killer)
	_left = SPECT_TIME
	_vel = Vector3.ZERO
	var pose := desired_pose(target.global_transform)
	global_position = pose[0]
	camera.global_position = pose[0]
	_look(pose[1])
	label.text = callsign_of(killer)
	label.visible = true
	_place_label()
	camera.current = true
	_active = true
	return true


## Hands back to the camera that was current before. Safe to call when not active.
func stop() -> void:
	if not _active:
		return
	_active = false
	label.visible = false
	camera.current = false
	if _prev != null and is_instance_valid(_prev) and _prev.is_inside_tree():
		_prev.current = _prev_current
	_prev = null
	target = null
	finished.emit()


## Moves the camera on its spring and counts down. Tests call it with their own delta.
func step(delta: float) -> void:
	if not _active:
		return
	if target == null or not is_instance_valid(target) or not target.is_inside_tree():
		stop()
		return
	var pose := desired_pose(target.global_transform)
	var k := SPECT_SPRING
	var c := 2.0 * sqrt(k)
	var p := camera.global_position
	_vel += ((pose[0] - p) * k - _vel * c) * delta
	camera.global_position = p + _vel * delta
	_look(pose[1])
	_place_label()
	_left -= delta
	if _left <= 0.0:
		stop()


func time_left() -> float:
	return _left if _active else 0.0


func _look(at: Vector3) -> void:
	if camera.global_position.distance_squared_to(at) > 0.0001:
		camera.look_at(at, Vector3.UP)


func _place_label() -> void:
	if target != null and is_instance_valid(target):
		label.global_position = target.global_position + Vector3.UP * SPECT_LABEL_HEIGHT


func _hook() -> void:
	if not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group("game_events"):
		var e := n as Node
		var id := e.get_instance_id()
		if e.has_signal("died") and not _hooked.has("%d:died" % id) and _args(e, "died") == 2:
			e.connect("died", _on_died)
			_hooked["%d:died" % id] = true
		if e.has_signal("kill") and not _hooked.has("%d:kill" % id) and _args(e, "kill") == 3:
			e.connect("kill", _on_kill)
			_hooked["%d:kill" % id] = true
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		for sig in ["respawned", "spawned"]:
			var key := "%d:%s" % [player.get_instance_id(), sig]
			if player.has_signal(sig) and not _hooked.has(key):
				var argc := _args(player, sig)
				player.connect(sig, stop.unbind(argc) if argc > 0 else stop)
				_hooked[key] = true


static func _args(node: Node, sig: String) -> int:
	for d in node.get_signal_list():
		if str(d["name"]) == sig:
			return (d["args"] as Array).size()
	return -1


func _is_player(n: Variant) -> bool:
	if not (n is Node) or not is_instance_valid(n):
		return false
	var node := n as Node
	var player := get_tree().get_first_node_in_group("player")
	return player != null and (node == player or player.is_ancestor_of(node))


func _on_died(runner: Variant, killer: Variant) -> void:
	if _is_player(runner) and killer is Node3D and not _is_player(killer):
		start(killer)


func _on_kill(killer: Variant, victim: Variant, _headshot: Variant) -> void:
	_on_died(victim, killer)
