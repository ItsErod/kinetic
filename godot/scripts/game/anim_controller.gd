extends AnimationTree
## KINETIC animation controller: an AnimationTree state machine for the soldier body (game/soldier_body.gd),
## driven by a movement state. States: idle, walk, sprint, crouch, slide, jump, fall, land, wallrun_left,
## wallrun_right, mantle, vault, ledge_hang (plus roll and slide_kick from game/anim_clips_parkour.gd).
## Clips are built in code (game/anim_clips.gd). Real clips can replace them by state name: put
## res://assets/local/anims/<state>.glb (git-ignored, never committed) and it is swapped in at startup.
## Wiring: preload helper, not a PARTS entry. Add it as a child of a soldier body (its root_node is ".."):
##   const AnimController = preload("res://scripts/game/anim_controller.gd")
##   var ac = AnimController.new(); body.add_child(ac); ac.follow(player_or_bot)
## or call update(inputs, delta) yourself every frame. Joins group "anim_controllers".
## Inputs are the player anim state contract (docs/kb/05-decisions.md): a body's get_anim_state() Dictionary,
## read by follow(node), passed to update(inputs, delta), or pushed with set_anim_state(inputs). Missing keys count
## as false or zero. A node can also set meta "anim_state" to force a state. Numbers live in game/anim_tuning.gd.

signal state_changed(from: String, to: String)

const AnimTuning = preload("res://scripts/game/anim_tuning.gd")
const AnimClips = preload("res://scripts/game/anim_clips.gd")
const SoldierBody = preload("res://scripts/game/soldier_body.gd")
const AnimClipsParkour = preload("res://scripts/game/anim_clips_parkour.gd")
const AnimParkour = preload("res://scripts/game/anim_parkour.gd")
## k01: extra Kimodo clips loaded from external_dir into the library (not states; read them with has_clip and get_clip).
const EXTRA_CLIPS: Array[String] = ["run", "run_start", "run_stop", "walk_strafe_left", "walk_strafe_right", "walk_backpedal", "wall_climb", "tablet_raise", "slide_low_full", "wallrun_left_full", "wallrun_right_full"]
const EXTRA_LOOPING: Array[String] = ["run", "walk_strafe_left", "walk_strafe_right", "walk_backpedal"]

## Folder of optional real clips (glb, gltf, tres or res), one per state name.
@export var external_dir := "res://assets/local/anims/"
## Load real clips from external_dir when this node enters the tree.
@export var load_external := true
## Add the parkour procedural layer (landing impact, wall run lean by speed, falling arms, hand plants) to the body.
@export var procedural_layer := true

var state := "idle"
## Global playback multiplier (the debug viewer changes it).
var debug_speed := 1.0
## States whose clip came from external_dir.
var external_loaded: Array[String] = []
## Last inputs used by update() (for debug readouts).
var last_inputs: Dictionary = {}
## Time step of the last update() and how many updates ran (game/anim_parkour.gd keeps its timers in step).
var last_delta := 0.0
var update_count := 0

var _machine: AnimationNodeStateMachine
var _follow: Node = null
var _forced := ""
var _air := false
var _peak_fall := 0.0
var _land_t := 0.0
var _roll_t := 0.0
var _rate := 1.0
var _external_done := false
var _pushed: Dictionary = {}
var _has_pushed := false
## k01: true when the walk state plays the walk, run and sprint speed mix; last ground speed for it.
var _loco_blend := false
var _loco_speed := 0.0


func _init() -> void:
	name = "AnimController"
	add_to_group("anim_controllers")
	root_node = NodePath("..")
	var lib := AnimClips.build_library()
	AnimClipsParkour.add_to(lib)
	add_animation_library("", lib)
	_build_machine()
	active = true


func _ready() -> void:
	if load_external and not _external_done:
		load_external_clips(external_dir)
	if procedural_layer:
		add_procedural_layer()


## Adds the parkour procedural layer (game/anim_parkour.gd) to the body's Skeleton3D once. Returns it.
func add_procedural_layer() -> Node:
	var body := get_parent()
	if body == null:
		return null
	var sk := body.get_node_or_null("Skeleton3D") as Skeleton3D
	if sk == null:
		return null
	for c in sk.get_children():
		if c.is_in_group("anim_parkour"):
			return c
	var layer: Node = AnimParkour.new()
	layer.set("controller", self)
	sk.add_child(layer)
	return layer


func _process(delta: float) -> void:
	if _follow == null:
		if _has_pushed:
			update(_pushed, delta)
		return
	if not is_instance_valid(_follow):
		_follow = null
		return
	update(inputs_from(_follow), delta)


## Drive this controller from a CharacterBody3D (player.gd, range bots) every frame.
func follow(node: Node) -> void:
	_follow = node


func states() -> Array[String]:
	var out: Array[String] = []
	var lib := get_animation_library("")
	for s in AnimTuning.STATES:
		if lib.has_animation(s):
			out.append(s)
	return out


func has_state(s: String) -> bool:
	return get_animation_library("").has_animation(s)


func playback() -> AnimationNodeStateMachinePlayback:
	return get("parameters/playback")


## Rebuilds the state machine from the current library (after clips were added or swapped).
func rebuild() -> void:
	_build_machine()


func _build_machine() -> void:
	_machine = AnimationNodeStateMachine.new()
	var list := states()
	var clib := get_animation_library("")
	_loco_blend = "walk" in external_loaded and clib.has_animation("run") and clib.has_animation("sprint")
	var i := 0
	for s in list:
		var bt := AnimationNodeBlendTree.new()
		if s == "walk" and _loco_blend:
			bt.add_node("anim", _loco_space(), Vector2(0, 0))
		else:
			var an := AnimationNodeAnimation.new()
			an.animation = StringName(s)
			bt.add_node("anim", an, Vector2(0, 0))
		bt.add_node("seek", AnimationNodeTimeSeek.new(), Vector2(200, 0))
		bt.add_node("scale", AnimationNodeTimeScale.new(), Vector2(400, 0))
		bt.connect_node("seek", 0, "anim")
		bt.connect_node("scale", 0, "seek")
		bt.connect_node("output", 0, "scale")
		_machine.add_node(StringName(s), bt, Vector2(200 * (i % 5), 120 * (i / 5)))
		i += 1
	for a in list:
		for b in list:
			if a == b:
				continue
			var tr := AnimationNodeStateMachineTransition.new()
			tr.xfade_time = float(AnimTuning.XFADE.get(b, AnimTuning.XFADE_DEFAULT))
			tr.switch_mode = AnimationNodeStateMachineTransition.SWITCH_MODE_IMMEDIATE
			tr.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_ENABLED
			_machine.add_transition(StringName(a), StringName(b), tr)
	if list.has("idle"):
		var st := AnimationNodeStateMachineTransition.new()
		st.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
		_machine.add_transition(&"Start", &"idle", st)
	tree_root = _machine
	if not list.has(state):
		state = "idle"


## k01: the walk state's speed driven mix of the walk, run and sprint clips (sync on, one TimeScale per point).
func _loco_space() -> AnimationNodeBlendSpace1D:
	var bs := AnimationNodeBlendSpace1D.new()
	bs.sync = true
	bs.min_space = float(AnimTuning.CLIP_SPEED["walk"])
	bs.max_space = float(AnimTuning.CLIP_SPEED["sprint"])
	for c in ["walk", "run", "sprint"]:
		var pt := AnimationNodeBlendTree.new()
		var a := AnimationNodeAnimation.new()
		a.animation = StringName(c)
		pt.add_node("anim", a, Vector2(0, 0))
		pt.add_node("ts", AnimationNodeTimeScale.new(), Vector2(200, 0))
		pt.connect_node("ts", 0, "anim")
		pt.connect_node("output", 0, "ts")
		bs.add_blend_point(pt, float(AnimTuning.CLIP_SPEED[c]))
	return bs


## Picks a state from movement inputs (pure, no landing timers). Inputs follow the player anim state contract in
## docs/kb/05-decisions.md (speed, vel_local, on_floor, crouched, sprinting, sliding, wallrun_side, mantling,
## mantle_t, vaulting, air_time, optional ledge); missing keys count as false or zero. Also accepted: state (forces
## a state), vertical_speed, mantle_height (vault when low), slide_kick.
static func pick_state(inputs: Dictionary) -> String:
	if bool(inputs.get("ledge", false)) or bool(inputs.get("ledge_hang", false)):
		return "ledge_hang"
	if bool(inputs.get("vaulting", false)):
		return "vault"
	if bool(inputs.get("mantling", false)) or bool(inputs.get("mantle", false)):
		if inputs.has("mantle_height"):
			return "vault" if float(inputs["mantle_height"]) <= AnimTuning.VAULT_MAX_HEIGHT else "mantle"
		return "mantle"
	if bool(inputs.get("slide_kick", false)):
		return "slide_kick"
	if bool(inputs.get("sliding", false)):
		return "slide"
	var side := float(inputs.get("wallrun_side", 0.0))
	if side != 0.0 and bool(inputs.get("wallrunning", true)):
		return "wallrun_left" if side < 0.0 else "wallrun_right"
	if not bool(inputs.get("on_floor", true)):
		return "jump" if vertical_speed(inputs) > AnimTuning.JUMP_RISE_SPEED else "fall"
	if bool(inputs.get("crouched", false)):
		return "crouch"
	var speed := float(inputs.get("speed", 0.0))
	if speed < AnimTuning.IDLE_SPEED:
		return "idle"
	if inputs.has("sprinting"):
		return "sprint" if bool(inputs["sprinting"]) else "walk"
	if speed >= AnimTuning.SPRINT_SPEED_MIN:
		return "sprint"
	return "walk"


## Vertical speed from vertical_speed, else vel_local.y.
static func vertical_speed(inputs: Dictionary) -> float:
	if inputs.has("vertical_speed"):
		return float(inputs["vertical_speed"])
	var v = inputs.get("vel_local", Vector3.ZERO)
	return (v as Vector3).y if v is Vector3 else 0.0


## Reads the anim state of a body. Uses its get_anim_state() (the contract) when it has one; otherwise builds the
## same keys duck typed from velocity, is_on_floor(), crouched and ability children with sliding (slide.gd),
## running and side (wallrun.gd), active, t, start and target (mantle.gd). Meta "anim_inputs" (Dictionary) is
## merged on top and meta "anim_state" forces a state.
static func inputs_from(node: Node) -> Dictionary:
	var d := {}
	if node == null:
		return d
	if node.has_method("get_anim_state"):
		var got = node.call("get_anim_state")
		if got is Dictionary:
			d = (got as Dictionary).duplicate()
	else:
		var v := Vector3.ZERO
		if "velocity" in node:
			v = node.get("velocity")
		var local := v
		if node is Node3D and (node as Node3D).is_inside_tree():
			local = (node as Node3D).global_basis.orthonormalized().inverse() * v
		d["speed"] = Vector2(v.x, v.z).length()
		d["vel_local"] = local
		d["on_floor"] = node.call("is_on_floor") if node.has_method("is_on_floor") else true
		d["crouched"] = bool(node.get("crouched")) if "crouched" in node else false
		d["sprinting"] = bool(d["on_floor"]) and float(d["speed"]) >= AnimTuning.SPRINT_SPEED_MIN
		d["wallrun_side"] = 0.0
		for c in node.get_children():
			if "sliding" in c:
				d["sliding"] = bool(c.get("sliding"))
			if "running" in c and "side" in c and bool(c.get("running")):
				d["wallrun_side"] = signf(float(c.get("side")))
			if "active" in c and "start" in c and "target" in c and bool(c.get("active")):
				var a: Vector3 = c.get("start")
				var b: Vector3 = c.get("target")
				var vault := b.y - a.y <= AnimTuning.VAULT_MAX_HEIGHT
				d["mantling"] = not vault
				d["vaulting"] = vault
				d["mantle_t"] = float(c.get("t")) if "t" in c else 0.0
	if node.has_meta("anim_inputs"):
		var extra = node.get_meta("anim_inputs")
		if extra is Dictionary:
			for k in extra:
				d[k] = extra[k]
	if node.has_meta("anim_state"):
		d["state"] = str(node.get_meta("anim_state"))
	return d


## Feeds a contract dictionary from outside (soldier_factory bodies, remote players). Used every frame by _process
## when this controller follows no node.
func set_anim_state(inputs: Dictionary) -> void:
	_pushed = inputs
	_has_pushed = true


## Feeds one frame of inputs. Returns the state now playing (or traveling to).
func update(inputs: Dictionary, delta: float) -> String:
	last_inputs = inputs
	last_delta = delta * debug_speed
	update_count += 1
	var s := str(inputs.get("state", "")) if inputs.has("state") else pick_state(inputs)
	var on_floor := bool(inputs.get("on_floor", true))
	var speed := float(inputs.get("speed", 0.0))
	if not on_floor:
		_air = true
		_peak_fall = maxf(_peak_fall, -vertical_speed(inputs))
	elif _air:
		_air = false
		if _peak_fall >= AnimTuning.ROLL_FALL_SPEED and speed >= AnimTuning.IDLE_SPEED and has_state("roll"):
			_roll_t = AnimTuning.ROLL_TIME
			_land_t = 0.0
		else:
			_land_t = AnimTuning.LAND_TIME
		_peak_fall = 0.0
	if s in ["idle", "walk", "sprint", "crouch"]:
		if _roll_t > 0.0:
			s = "roll"
		elif _land_t > 0.0:
			s = "land"
	else:
		_land_t = 0.0
		_roll_t = 0.0
	_land_t = maxf(_land_t - delta, 0.0)
	_roll_t = maxf(_roll_t - delta, 0.0)
	_rate = cycle_rate(s, speed)
	_loco_speed = speed
	if s == "sprint" and "sprint" in external_loaded:
		_rate = loco_rate("sprint", speed)
	elif s == "walk" and "walk" in external_loaded:
		_rate = 1.0 if _loco_blend else loco_rate("walk", speed)
	if _forced == "":
		set_state(s)
	_apply_rates()
	return state


## Play rate for speed driven cycles.
static func cycle_rate(s: String, speed: float) -> float:
	var base := 0.0
	match s:
		"walk":
			base = AnimTuning.WALK_CYCLE_SPEED
		"sprint", "wallrun_left", "wallrun_right":
			base = AnimTuning.SPRINT_CYCLE_SPEED
		"crouch":
			if speed < AnimTuning.IDLE_SPEED:
				return 0.0
			base = AnimTuning.CROUCH_CYCLE_SPEED
		_:
			return 1.0
	return clampf(speed / base, AnimTuning.CYCLE_RATE_MIN, AnimTuning.CYCLE_RATE_MAX)


## k01 cadence: walk, run and sprint weights by ground speed (linear between the authored clip speeds). Sums to 1.
static func loco_weights(speed: float) -> Dictionary:
	var cw := float(AnimTuning.CLIP_SPEED["walk"])
	var cr := float(AnimTuning.CLIP_SPEED["run"])
	var cs := float(AnimTuning.CLIP_SPEED["sprint"])
	if speed <= cw:
		return {"walk": 1.0, "run": 0.0, "sprint": 0.0}
	if speed < cr:
		var t := (speed - cw) / (cr - cw)
		return {"walk": 1.0 - t, "run": t, "sprint": 0.0}
	if speed < cs:
		var u := (speed - cr) / (cs - cr)
		return {"walk": 0.0, "run": 1.0 - u, "sprint": u}
	return {"walk": 0.0, "run": 0.0, "sprint": 1.0}


## k01 cadence: play rate of a locomotion clip so the feet match the ground, clamped to the cycle rate limits.
static func loco_rate(clip: String, speed: float) -> float:
	var cs := float(AnimTuning.CLIP_SPEED.get(clip, 0.0))
	if cs <= 0.0:
		return 1.0
	return clampf(speed / cs, AnimTuning.CYCLE_RATE_MIN, AnimTuning.CYCLE_RATE_MAX)


## Travels to a state with its cross fade. One shot states restart when entered again.
func set_state(s: String) -> void:
	if not has_state(s):
		return
	var pb := playback()
	if s == state:
		return
	var from := state
	state = s
	if pb != null:
		pb.travel(StringName(s))
	if not (s in AnimClips.LOOPING):
		set("parameters/%s/seek/seek_request" % s, 0.0)
	state_changed.emit(from, s)


## Debug: hold a state regardless of inputs. An empty string releases it.
func force_state(s: String) -> void:
	_forced = s if has_state(s) else ""
	if _forced != "":
		set_state(_forced)
		set("parameters/%s/seek/seek_request" % _forced, 0.0)


func forced_state() -> String:
	return _forced


## Debug: jump the current state's clip to time t (seconds).
func seek(t: float) -> void:
	set("parameters/%s/seek/seek_request" % state, clampf(t, 0.0, clip_length(state)))


func clip_length(s: String) -> float:
	var lib := get_animation_library("")
	return lib.get_animation(s).length if lib.has_animation(s) else 0.0


## k01: true when the library has a clip with this name (state clips and EXTRA_CLIPS).
func has_clip(n: String) -> bool:
	return get_animation_library("").has_animation(n)


## k01: the clip with this name, or null when absent. tablet_raise is full body: the wrist tablet uses only its LeftShoulder, LeftUpperArm, LeftLowerArm and LeftHand tracks.
func get_clip(n: String) -> Animation:
	var lib := get_animation_library("")
	return lib.get_animation(n) if lib.has_animation(n) else null


func play_position() -> float:
	var pb := playback()
	return pb.get_current_play_position() if pb != null else 0.0


func current_node() -> String:
	var pb := playback()
	return str(pb.get_current_node()) if pb != null else ""


## State name -> weight (the current state and, while fading, the one it fades from).
func blend_weights() -> Dictionary:
	var pb := playback()
	var out := {}
	if pb == null:
		return out
	var cur := str(pb.get_current_node())
	var from := str(pb.get_fading_from_node())
	var flen := pb.get_fading_length()
	if from != "" and from != cur and flen > 0.0:
		var w := clampf(pb.get_fading_position() / flen, 0.0, 1.0)
		out[cur] = w
		out[from] = 1.0 - w
	elif cur != "":
		out[cur] = 1.0
	return out


func _apply_rates() -> void:
	for s in states():
		var r := (_rate if s == state else 1.0) * debug_speed
		if s in external_loaded and float(AnimTuning.LEN.get(s, 0.0)) > 0.0:
			var k := clip_length(s) / float(AnimTuning.LEN[s])
			if not (s in AnimClips.LOOPING):
				r = clampf(k, 0.5, 8.0) * debug_speed
			elif s != "walk" and s != "sprint":
				r *= k
		set("parameters/%s/scale/scale" % s, r)
		if _loco_blend:
			var lo := float(AnimTuning.CLIP_SPEED["walk"])
			var hi := float(AnimTuning.CLIP_SPEED["sprint"])
			set("parameters/walk/anim/blend_position", clampf(_loco_speed, lo, hi))
			var i := 0
			for c in ["walk", "run", "sprint"]:
				set("parameters/walk/anim/%d/ts/scale" % i, loco_rate(c, _loco_speed) * debug_speed)
				i += 1


# --- Optional real clips ---

## Bone name aliases for common rigs (Mixamo style) to the Godot humanoid profile names the body uses.
const ALIASES := {
	"Spine1": "Chest", "Spine2": "Chest", "LeftArm": "LeftUpperArm", "RightArm": "RightUpperArm",
	"LeftForeArm": "LeftLowerArm", "RightForeArm": "RightLowerArm", "LeftUpLeg": "LeftUpperLeg",
	"RightUpLeg": "RightUpperLeg", "LeftLeg": "LeftLowerLeg", "RightLeg": "RightLowerLeg",
	"LeftToeBase": "", "RightToeBase": "",
}


## Swaps in real clips from dir by state name. Returns the states that were replaced or added.
func load_external_clips(dir: String) -> Array[String]:
	_external_done = true
	var out: Array[String] = []
	if not DirAccess.dir_exists_absolute(dir):
		return out
	var lib := get_animation_library("")
	for s in AnimTuning.STATES:
		var anim := _load_one(dir, s)
		if anim == null:
			continue
		if lib.has_animation(s):
			lib.remove_animation(s)
		lib.add_animation(s, anim)
		out.append(s)
	for s in EXTRA_CLIPS:
		var extra := _load_one(dir, s)
		if extra == null:
			continue
		if lib.has_animation(s):
			lib.remove_animation(s)
		lib.add_animation(s, extra)
		out.append(s)
	external_loaded = out
	if out.size() > 0:
		_build_machine()
	return out


func _load_one(dir: String, s: String) -> Animation:
	for ext in ["glb", "gltf", "tres", "res"]:
		var path := dir.path_join(s + "." + ext)
		var res: Variant = null
		if ResourceLoader.exists(path):
			res = ResourceLoader.load(path)
		elif (ext == "glb" or ext == "gltf") and FileAccess.file_exists(path):
			res = _gltf_scene(path)
		if res == null:
			continue
		var anim := _animation_from(res)
		if anim != null:
			var r := retarget(anim)
			r.loop_mode = Animation.LOOP_LINEAR if (s in AnimClips.LOOPING or s in EXTRA_LOOPING) else Animation.LOOP_NONE
			return r
	return null


static func _gltf_scene(path: String) -> Node:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(ProjectSettings.globalize_path(path), st) != OK:
		return null
	return doc.generate_scene(st)


static func _animation_from(res: Variant) -> Animation:
	if res is Animation:
		return res
	var node: Node = null
	var owned := false
	if res is PackedScene:
		node = (res as PackedScene).instantiate()
		owned = true
	elif res is Node:
		node = res
		owned = true
	if node == null:
		return null
	var out: Animation = null
	var players := node.find_children("*", "AnimationPlayer", true, false)
	if node is AnimationPlayer:
		players.push_front(node)
	for p in players:
		var ap := p as AnimationPlayer
		for n in ap.get_animation_list():
			if str(n) != "RESET":
				out = ap.get_animation(n).duplicate(true)
				break
		if out != null:
			break
	if owned:
		node.free()
	return out


## Maps an imported clip's tracks onto "Skeleton3D:<Bone>" paths. Keeps rotation tracks for known bones and the
## Hips position track; drops everything else.
static func retarget(anim: Animation) -> Animation:
	var a: Animation = anim.duplicate(true)
	var known := SoldierBody.bone_names()
	for i in range(a.get_track_count() - 1, -1, -1):
		var bone := map_bone(str(a.track_get_path(i).get_concatenated_subnames()))
		var kind := a.track_get_type(i)
		var keep := bone != "" and known.has(bone) and (kind == Animation.TYPE_ROTATION_3D
			or (kind == Animation.TYPE_POSITION_3D and bone == "Hips"))
		if keep:
			a.track_set_path(i, AnimClips.track_path(bone))
		else:
			a.remove_track(i)
	return a


static func map_bone(raw: String) -> String:
	var b := raw
	for prefix in ["mixamorig:", "mixamorig_", "mixamorig", "DEF-", "Armature_"]:
		if b.begins_with(prefix):
			b = b.substr(prefix.length())
	if ALIASES.has(b):
		return str(ALIASES[b])
	return b
