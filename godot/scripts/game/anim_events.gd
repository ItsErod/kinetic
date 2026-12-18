extends Node
## KINETIC animation event bus (D30): turns animation moments into signals the audio and fx workers can use.
##
## Wiring: PARTS entry "res://scripts/game/anim_events.gd". Joins group "anim_events" (not "game_events": that group's
## first node is the event bridge, game/duet_event_bridge.gd, and other code calls get_first_node_in_group on it).
## Listeners: get_tree().get_first_node_in_group("anim_events").footstep.connect(...).
## Signals:
##   footstep(runner, foot, surface, strength)   foot "left" or "right"; surface from the floor (see below)
##   reload_mag_out(shooter), reload_mag_in(shooter), reload_bolt(shooter)
##   shell_eject(shooter, position, right_dir)    world position and the direction the case flies
##   weapon_raise(shooter), weapon_lower(shooter) the weapon comes up or goes down (sprint, tablet)
##   body_land(runner, strength)                  landing from a jump or fall
## Sources, all found through groups:
##   soldier_bodies with an AnimController child: clip markers (AnimTuning.EVENT_MARKERS, normalized times per state)
##     fire footsteps as the clip passes them, a fall or jump into a grounded state fires body_land, sprint in and
##     out fires weapon_lower and weapon_raise, the reloading input fires the three reload events on a timeline
##     (EVENT_RELOAD_MARKS) and firing fires shell_eject. The runner is the body's carrier (its parent), else the body.
##   viewmodel_arms (the player's view): its mag_out, mag_in, bolt_released and fired signals.
##   tablet_arm: raising it lowers the weapon, lowering it raises the weapon.
##   The FootstepPhase autoload (godot-claude systems/footstep_phase.gd), when present, gives the player's footsteps
##     and landings instead of the first person body's clips, so they are not doubled.
## emit_event(name, args) is the one door every event goes through; a controller or a test can call it directly.
## Surface: a downward ray from the runner; the collider's meta "surface", else the first of EVENT_SURFACES it is in
## as a group, else EVENT_SURFACE_DEFAULT ("concrete").

signal footstep(runner: Node, foot: String, surface: String, strength: float)
signal reload_mag_out(shooter: Node)
signal reload_mag_in(shooter: Node)
signal reload_bolt(shooter: Node)
signal shell_eject(shooter: Node, position: Vector3, right_dir: Vector3)
signal weapon_raise(shooter: Node)
signal weapon_lower(shooter: Node)
signal body_land(runner: Node, strength: float)

const AnimTuning = preload("res://scripts/game/anim_tuning.gd")

const EVENTS: Array[String] = ["footstep", "reload_mag_out", "reload_mag_in", "reload_bolt", "shell_eject",
	"weapon_raise", "weapon_lower", "body_land"]

## Events sent so far, by name (for tests and the debug viewer).
var counts: Dictionary = {}
## Turn the ray off (tests, or when physics is not running).
@export var probe_surface := true

var _tracks: Dictionary = {}     ## controller id -> per controller state
var _hooked: Dictionary = {}     ## node id -> true
var _footstep_phase: Node = null
var _tablets: Dictionary = {}    ## tablet arm id -> [node, was up]


func _init() -> void:
	name = "AnimEvents"
	add_to_group("anim_events")
	for e in EVENTS:
		counts[e] = 0


func _process(delta: float) -> void:
	scan()
	step_tablets()
	for id in _tracks.keys():
		var t: Dictionary = _tracks[id]
		var ctrl_v: Variant = t["ctrl"]
		if ctrl_v == null or not is_instance_valid(ctrl_v):
			_tracks.erase(id)
			continue
		var ctrl := ctrl_v as Node
		step_controller(ctrl, delta)


## The one door: emits name with args (args in the signal's order). Unknown names return false.
func emit_event(event_name: String, args: Array = []) -> bool:
	if not EVENTS.has(event_name):
		return false
	counts[event_name] = int(counts.get(event_name, 0)) + 1
	var call_args: Array = [event_name]
	call_args.append_array(args)
	callv("emit_signal", call_args)
	return true


## Finds new controllers, viewmodels, tablet arms and the FootstepPhase autoload.
func scan() -> void:
	if not is_inside_tree():
		return
	var tree := get_tree()
	for b in tree.get_nodes_in_group("soldier_bodies"):
		for c in (b as Node).get_children():
			if c is AnimationTree and "last_inputs" in c and not _tracks.has(c.get_instance_id()):
				track(c)
	for vm in tree.get_nodes_in_group("viewmodel_arms"):
		_hook_viewmodel(vm as Node)
	for ta in tree.get_nodes_in_group("tablet_arm"):
		_hook_tablet(ta as Node)
	var fp := tree.root.get_node_or_null("FootstepPhase")
	if fp != null and fp != _footstep_phase:
		_footstep_phase = fp
		if fp.has_signal("step"):
			fp.connect("step", _on_phase_step)
		if fp.has_signal("landed"):
			fp.connect("landed", _on_phase_landed)


## Starts watching an AnimController.
func track(ctrl: Node) -> void:
	_tracks[ctrl.get_instance_id()] = {
		"ctrl": ctrl, "state": str(ctrl.get("state")), "phase": -1.0, "updates": -1,
		"reload_t": -1.0, "was_reloading": false, "was_firing": false, "fall_speed": 0.0,
		"shots": -1,
	}


## Advances one controller's events (called every frame; tests call it by hand).
func step_controller(ctrl: Node, delta: float) -> void:
	var t: Dictionary = _tracks.get(ctrl.get_instance_id(), {})
	if t.is_empty():
		track(ctrl)
		t = _tracks[ctrl.get_instance_id()]
	var inputs: Dictionary = ctrl.get("last_inputs") if ctrl.get("last_inputs") is Dictionary else {}
	var state := str(ctrl.get("state"))
	var runner := runner_of(ctrl)
	var prev_state := str(t["state"])
	# Track the fall speed while airborne, for the landing strength.
	if prev_state in AnimTuning.EVENT_AIR_STATES:
		var vs := float(inputs.get("vertical_speed", 0.0))
		t["fall_speed"] = maxf(float(t["fall_speed"]), -vs)
	if state != prev_state:
		_on_state_change(t, runner, prev_state, state)
		t["state"] = state
		t["phase"] = -1.0
	# Clip markers.
	var length: float = ctrl.call("clip_length", state) if ctrl.has_method("clip_length") else 0.0
	if length > 0.0 and AnimTuning.EVENT_MARKERS.has(state) and not _skip_footsteps(ctrl):
		var pos: float = ctrl.call("play_position") if ctrl.has_method("play_position") else 0.0
		var phase := fposmod(pos / length, 1.0)
		var last := float(t["phase"])
		if last >= 0.0:
			for m in AnimTuning.EVENT_MARKERS[state]:
				var at := float(m[0])
				if crossed(last, phase, at):
					_marker(str(m[1]), runner, state, inputs)
		t["phase"] = phase
	# Reloads (third person): a timeline from the reloading input's rising edge.
	var reloading := bool(inputs.get("reloading", false))
	if reloading and not bool(t["was_reloading"]):
		t["reload_t"] = 0.0
	t["was_reloading"] = reloading
	if float(t["reload_t"]) >= 0.0:
		var before := float(t["reload_t"])
		var after := before + delta
		for ev in AnimTuning.EVENT_RELOAD_MARKS:
			var at2 := float(AnimTuning.EVENT_RELOAD_MARKS[ev]) * AnimTuning.EVENT_RELOAD_TIME
			if before < at2 and after >= at2:
				emit_event(str(ev), [runner])
		t["reload_t"] = after if after < AnimTuning.EVENT_RELOAD_TIME else -1.0
	# Shots: a shots counter in the inputs when there is one, else the firing input's rising edge.
	var firing := bool(inputs.get("firing", false))
	if inputs.has("shots"):
		var shots := int(inputs["shots"])
		if int(t["shots"]) >= 0 and shots > int(t["shots"]):
			for i in mini(shots - int(t["shots"]), 4):
				_eject_third_person(ctrl, runner)
		t["shots"] = shots
	elif firing and not bool(t["was_firing"]):
		_eject_third_person(ctrl, runner)
	t["was_firing"] = firing


## True when going from phase a to phase b (both 0 to 1, wrapping) passes at.
static func crossed(a: float, b: float, at: float) -> bool:
	if a == b:
		return false
	if b > a:
		return at > a and at <= b
	# Wrapped past the end of the clip.
	return at > a or at <= b


## Footstep strength for a speed and a state.
static func step_strength(speed: float, state: String) -> float:
	var k := clampf(speed / AnimTuning.EVENT_STEP_FULL_SPEED, AnimTuning.EVENT_STEP_MIN, 1.2)
	return k * float(AnimTuning.EVENT_STEP_STATE.get(state, 1.0))


## The node a controller animates for: the soldier body's parent (the carrier), else the body.
static func runner_of(ctrl: Node) -> Node:
	var body := ctrl.get_parent()
	if body == null:
		return ctrl
	var p := body.get_parent()
	if p != null and p.has_meta("soldier") and p.get_meta("soldier") == body:
		return p
	if body.is_in_group("soldier_bodies") and p is CharacterBody3D:
		return p
	if p != null and p.is_in_group("fp_body") and p.is_inside_tree():
		var pl := p.get_tree().get_first_node_in_group("player")
		if pl != null:
			return pl
	return body


## The floor under a runner.
func surface_under(runner: Node) -> String:
	if not probe_surface or not (runner is Node3D) or not (runner as Node3D).is_inside_tree():
		return AnimTuning.EVENT_SURFACE_DEFAULT
	var r := runner as Node3D
	var world := r.get_world_3d()
	if world == null:
		return AnimTuning.EVENT_SURFACE_DEFAULT
	var from := r.global_position + Vector3.UP * 0.2
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * AnimTuning.EVENT_SURFACE_RAY)
	if r is CollisionObject3D:
		q.exclude = [(r as CollisionObject3D).get_rid()]
	var hit := world.direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return AnimTuning.EVENT_SURFACE_DEFAULT
	return surface_of(hit.get("collider") as Node)


static func surface_of(n: Node) -> String:
	if n == null:
		return AnimTuning.EVENT_SURFACE_DEFAULT
	if n.has_meta("surface"):
		return str(n.get_meta("surface"))
	for s in AnimTuning.EVENT_SURFACES:
		if n.is_in_group(s):
			return s
	return AnimTuning.EVENT_SURFACE_DEFAULT


func _marker(ev: String, runner: Node, state: String, inputs: Dictionary) -> void:
	if ev == "footstep_l" or ev == "footstep_r":
		var foot := "left" if ev == "footstep_l" else "right"
		var k := step_strength(float(inputs.get("speed", 0.0)), state)
		emit_event("footstep", [runner, foot, surface_under(runner), k])
	elif EVENTS.has(ev):
		emit_event(ev, [runner])


func _on_state_change(t: Dictionary, runner: Node, from: String, to: String) -> void:
	if from in AnimTuning.EVENT_AIR_STATES and not (to in AnimTuning.EVENT_AIR_STATES):
		if not _phase_owns(runner):
			var k := clampf(float(t["fall_speed"]) / AnimTuning.EVENT_LAND_FULL_SPEED, 0.2, 1.5)
			emit_event("body_land", [runner, k])
		t["fall_speed"] = 0.0
	if to == "sprint" and from != "sprint":
		emit_event("weapon_lower", [runner])
	elif from == "sprint" and to != "sprint":
		emit_event("weapon_raise", [runner])


func _eject_third_person(ctrl: Node, runner: Node) -> void:
	var body := ctrl.get_parent() as Node3D
	var pos := Vector3.ZERO
	var right := Vector3.RIGHT
	if body != null and body.is_inside_tree():
		var sk := body.get_node_or_null("Skeleton3D") as Skeleton3D
		var att := sk.get_node_or_null("RightHandPart") as Node3D if sk != null else null
		pos = att.global_position if att != null else body.global_position + Vector3.UP * 1.3
		right = body.global_basis.x.normalized()
	emit_event("shell_eject", [runner, pos, right])


# --- First person sources ---

func _hook_viewmodel(vm: Node) -> void:
	var id := vm.get_instance_id()
	if _hooked.has(id):
		return
	_hooked[id] = true
	var pairs := {"mag_out": "reload_mag_out", "mag_in": "reload_mag_in", "bolt_released": "reload_bolt"}
	for sig in pairs:
		if vm.has_signal(sig):
			vm.connect(sig, _on_vm_simple.bind(str(pairs[sig]), vm))
	if vm.has_signal("fired"):
		vm.connect("fired", _on_vm_fired.bind(vm))


func _hook_tablet(ta: Node) -> void:
	if not _tablets.has(ta.get_instance_id()):
		_tablets[ta.get_instance_id()] = [ta, float(ta.get("raise")) >= 0.5]


## Raising the tablet lowers the weapon and lowering it raises the weapon (the 0.5 crossing of its raise value).
func step_tablets() -> void:
	for id in _tablets.keys():
		var e: Array = _tablets[id]
		var tn := e[0] as Node
		if tn == null or not is_instance_valid(tn):
			_tablets.erase(id)
			continue
		var up := float(tn.get("raise")) >= 0.5
		if up != bool(e[1]):
			e[1] = up
			emit_event("weapon_lower" if up else "weapon_raise", [_player_or(tn)])


func _on_vm_simple(ev: String, vm: Node) -> void:
	emit_event(ev, [_player_or(vm)])


func _on_vm_fired(vm: Node) -> void:
	var rig := vm.get("rig") as Node3D
	var pos := Vector3.ZERO
	var right := Vector3.RIGHT
	if rig != null and rig.is_inside_tree():
		pos = rig.global_transform * AnimTuning.EVENT_EJECT_OFFSET
		right = rig.global_basis.x.normalized()
	emit_event("shell_eject", [_player_or(vm), pos, right])


func _player_or(n: Node) -> Node:
	if n.is_inside_tree():
		var p := n.get_tree().get_first_node_in_group("player")
		if p != null:
			return p
	return n


## The FootstepPhase autoload owns the player's footsteps and landings when it exists.
func _phase_owns(runner: Node) -> bool:
	return _footstep_phase != null and runner != null and runner.is_in_group("player")


func _skip_footsteps(ctrl: Node) -> bool:
	return _phase_owns(runner_of(ctrl))


func _on_phase_step(foot: String, strength: float) -> void:
	var p := get_tree().get_first_node_in_group("player")
	var f := "left" if foot.to_lower().begins_with("l") else "right"
	emit_event("footstep", [p, f, surface_under(p), strength])


func _on_phase_landed(strength: float) -> void:
	emit_event("body_land", [get_tree().get_first_node_in_group("player"), strength])
