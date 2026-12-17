extends Node
## Build gate replay (C24, KINETIC Pipeline, Dec 14 2026). Plays a scripted 60 to 90 second session from a JSON
## input file and writes replay.json (position trace summary, frame times, events, errors) plus 4 screenshots.
## Only active with "-- --replay=<file> --replay-out=<dir>" (file: res://, user:// or an absolute path).
## Without --replay it frees itself at once. --replay also turns quiet mode on (no mouse capture, no focus steal).
## Steps run one after another, timed in physics ticks so a run is the same on every machine. Step types:
##   wait {for}, warp {pos, face, space}, face {at, space}, pitch {deg}, hold {actions, for, taps, until},
##   tap {action}, goto {pos, space, timeout, radius}, shot {name}, mark {name}, bots {per_team}, bots_stop,
##   weapon {id}, fov {deg}, cam {pos, look_at, fov | off}, hud {on}, inject_error. space is "world" (default) or "course" (local to the parkour course node).
## --replay-inject-error makes the run raise a real SCRIPT ERROR on purpose (to test that the gate fails).

const QuietMode = preload("res://scripts/debug/quiet_mode.gd")
const HARD_LIMIT_S := 150.0
const STUCK_S := 5.0
const STUCK_EPS := 0.15
const TRACE_EVERY := 0.25
const FPS_SKIP_AFTER_WARP := 0.75
const MOVE_ACTIONS := ["move_forward", "move_back", "move_left", "move_right"]

var _active := false
var _file := ""
var _out := ""
var _inject := false
var _steps: Array = []
var _i := -1
var _step: Dictionary = {}
var _step_t := 0.0
var _taps_done := {}
var _tap_release := {}
var _held: Array[String] = []
var _t := 0.0
var _player: Node3D = null
var _course: Node3D = null
var _seed := 0
var _name := ""
var _trace: Array = []
var _trace_t := 0.0
var _last_moved_t := 0.0
var _last_pos := Vector3.ZERO
var _distance := 0.0
var _stuck := false
var _stuck_at := Vector3.ZERO
var _frames: Array[float] = []
var _fps_skip := 0.0
var _events := {}
var _marks: Array = []
var _shots: Array[String] = []
var _notes: Array[String] = []
var _bots_seen := 0
var _finished := false
var _start_ms := 0


func _ready() -> void:
	var args := OS.get_cmdline_args()
	args.append_array(OS.get_cmdline_user_args())
	for a in args:
		var s := str(a)
		if s.begins_with("--replay="):
			_file = s.substr("--replay=".length()).strip_edges()
		elif s.begins_with("--replay-out="):
			_out = s.substr("--replay-out=".length()).strip_edges()
		elif s == "--replay-inject-error":
			_inject = true
	if _file == "":
		set_process(false)
		set_physics_process(false)
		queue_free()
		return
	_active = true
	_start_ms = Time.get_ticks_msec()
	QuietMode.force(true)
	QuietMode.apply_window()
	QuietMode.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -100
	process_priority = -100
	if _out == "":
		_out = "user://replay"
	if _out.begins_with("res://") or _out.begins_with("user://"):
		_out = ProjectSettings.globalize_path(_out)
	DirAccess.make_dir_recursive_absolute(_out)
	if not _load(_file):
		_finish(2, "could not read replay file " + _file)
		return
	seed(_seed)
	print("REPLAY start ", _name, " steps=", _steps.size(), " seed=", _seed, " out=", _out)


func _load(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var data: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (data is Dictionary):
		return false
	var d: Dictionary = data
	_seed = int(d.get("seed", 0))
	_name = str(d.get("name", path.get_file()))
	var st: Variant = d.get("steps", [])
	if not (st is Array):
		return false
	_steps = st
	return true


func _find_refs() -> void:
	if _player == null or not is_instance_valid(_player):
		var p := get_tree().get_first_node_in_group("player")
		if p is Node3D:
			_player = p
			_last_pos = _player.global_position
			for sig in ["wall_run_started", "vault_started", "mantle_started", "slide_started", "jumped", "landed", "died"]:
				if _player.has_signal(sig):
					_player.connect(sig, _on_event.bind(sig))
	if _course == null or not is_instance_valid(_course):
		var c := get_tree().get_first_node_in_group("parkour_course")
		if c is Node3D:
			_course = c


func _on_event(_a: Variant = null, _b: Variant = null, sig: String = "") -> void:
	# Signals pass 1 or 2 args before the bound name; the bound name always comes last.
	var key := sig
	if key == "":
		key = str(_b) if _b is String else str(_a)
	_events[key] = int(_events.get(key, 0)) + 1


func _process(delta: float) -> void:
	if not _active or _finished:
		return
	if _t > 2.0 and _fps_skip <= 0.0 and delta > 0.0:
		_frames.append(delta * 1000.0)
	_fps_skip = maxf(_fps_skip - delta, 0.0)


func _physics_process(delta: float) -> void:
	if not _active or _finished:
		return
	_t += delta
	if (Time.get_ticks_msec() - _start_ms) / 1000.0 > HARD_LIMIT_S:
		_finish(3, "hard time limit reached")
		return
	_find_refs()
	_release_taps()
	_track(delta)
	if _stuck:
		_finish(4, "player stuck")
		return
	if _i < 0 or _step_done(delta):
		_next_step()


func _track(delta: float) -> void:
	if _player == null:
		return
	var pos := _player.global_position
	var moved := pos.distance_to(_last_pos)
	if moved < 3.0:
		_distance += moved
	_last_pos = pos
	_trace_t += delta
	if _trace_t >= TRACE_EVERY:
		_trace_t = 0.0
		_trace.append([snappedf(_t, 0.01), snappedf(pos.x, 0.01), snappedf(pos.y, 0.01), snappedf(pos.z, 0.01)])
	var moving := false
	for a in _held:
		if a in MOVE_ACTIONS:
			moving = true
	if not moving:
		_last_moved_t = _t
		_stuck_at = pos
		return
	if pos.distance_to(_stuck_at) > STUCK_EPS:
		_stuck_at = pos
		_last_moved_t = _t
	elif _t - _last_moved_t >= STUCK_S:
		_stuck = true
		_notes.append("STUCK at %s for %.1f s while holding %s (step %d)" % [str(pos), STUCK_S, str(_held), _i])


func _to_world(v: Variant, space: String) -> Vector3:
	var p := Vector3.ZERO
	if v is Array and (v as Array).size() >= 3:
		p = Vector3(float(v[0]), float(v[1]), float(v[2]))
	if space == "course" and _course != null:
		return _course.global_transform * p
	return p


func _face(target: Vector3) -> void:
	if _player == null:
		return
	var d := target - _player.global_position
	d.y = 0.0
	if d.length_squared() < 0.0001:
		return
	_player.rotation.y = atan2(-d.x, -d.z)


func _press(action: String) -> void:
	if InputMap.has_action(action):
		Input.action_press(action)
		if not (action in _held):
			_held.append(action)


func _release(action: String) -> void:
	if InputMap.has_action(action):
		Input.action_release(action)
	_held.erase(action)


func _release_all() -> void:
	for a in _held.duplicate():
		_release(a)
	_tap_release.clear()


func _tap(action: String) -> void:
	_press(action)
	_tap_release[action] = 3


func _release_taps() -> void:
	for a in _tap_release.keys():
		_tap_release[a] = int(_tap_release[a]) - 1
		if int(_tap_release[a]) <= 0:
			_tap_release.erase(a)
			_release(a)


func _next_step() -> void:
	_i += 1
	_step_t = 0.0
	_taps_done.clear()
	if _i >= _steps.size():
		_finish(0, "")
		return
	var s: Variant = _steps[_i]
	_step = s if s is Dictionary else {}
	_start_step()


func _start_step() -> void:
	var kind := str(_step.get("do", "wait"))
	var space := str(_step.get("space", "world"))
	match kind:
		"warp":
			if _player != null:
				_release_all()
				var p := _to_world(_step.get("pos", [0, 0.2, 0]), space)
				_player.global_position = p
				if _player is CharacterBody3D:
					(_player as CharacterBody3D).velocity = Vector3.ZERO
				if _step.has("face"):
					_face(_to_world(_step.get("face"), space))
				_last_pos = _player.global_position
				_stuck_at = _last_pos
				_last_moved_t = _t
				_fps_skip = FPS_SKIP_AFTER_WARP
		"face":
			_face(_to_world(_step.get("at", [0, 0, 0]), space))
		"pitch":
			if _player != null and _player.get("head") is Node3D:
				(_player.get("head") as Node3D).rotation.x = deg_to_rad(float(_step.get("deg", 0.0)))
		"hold":
			var acts: Variant = _step.get("actions", [])
			if acts is Array:
				for a in acts:
					_press(str(a))
		"tap":
			_tap(str(_step.get("action", "")))
		"goto":
			_press("move_forward")
		"shot":
			_shot(str(_step.get("name", "shot")))
		"mark":
			_mark(str(_step.get("name", "mark")))
		"bots":
			_bots(int(_step.get("per_team", 1)))
		"bots_stop":
			var bm := get_tree().get_first_node_in_group("bot_manager")
			if bm != null and bm.has_method("stop_match"):
				bm.call("stop_match")
		"weapon":
			_weapon(str(_step.get("id", "")))
		"cam":
			_judge_cam(_step)
		"hud":
			_set_hud(bool(_step.get("on", true)))
		"fov":
			# Gauntlet fixed judge cameras (KINETIC Pipeline, Dec 14 2026): same FOV every build.
			var deg := float(_step.get("deg", 75.0))
			if _player != null and _player.has_method("set_base_fov"):
				_player.call("set_base_fov", deg)
			else:
				var cam := get_viewport().get_camera_3d()
				if cam != null:
					cam.fov = deg
		"inject_error":
			if _inject:
				_raise_script_error()
		"release_all":
			_release_all()


func _step_done(delta: float) -> bool:
	_step_t += delta
	var kind := str(_step.get("do", "wait"))
	var dur := float(_step.get("for", 0.0))
	match kind:
		"wait":
			return _step_t >= dur
		"hold":
			var taps: Variant = _step.get("taps", [])
			if taps is Array:
				for k in range((taps as Array).size()):
					var tp: Variant = taps[k]
					if tp is Dictionary and not _taps_done.has(k) and _tap_due(tp as Dictionary):
						_taps_done[k] = true
						var act := str((tp as Dictionary).get("action", "jump"))
						if bool((tp as Dictionary).get("hold", false)):
							_press(act)
						else:
							_tap(act)
			var done := _step_t >= dur
			if _step.has("until") and _until_met(_step.get("until")):
				done = true
			if done and bool(_step.get("release", true)):
				var acts: Variant = _step.get("actions", [])
				if acts is Array:
					for a in acts:
						_release(str(a))
				if taps is Array:
					for tp in taps:
						if tp is Dictionary and bool((tp as Dictionary).get("hold", false)):
							_release(str((tp as Dictionary).get("action", "jump")))
			return done
		"goto":
			if _player == null:
				return true
			var space := str(_step.get("space", "world"))
			var target := _to_world(_step.get("pos", [0, 0, 0]), space)
			_face(target)
			var flat := target - _player.global_position
			flat.y = 0.0
			var arrived := flat.length() <= float(_step.get("radius", 1.0))
			var timeout := _step_t >= float(_step.get("timeout", 10.0))
			if arrived or timeout:
				_release("move_forward")
				if timeout and not arrived:
					_notes.append("goto step %d timed out %.1f m short" % [_i, flat.length()])
				return true
			return false
		_:
			return true


func _tap_due(tp: Dictionary) -> bool:
	if tp.has("at"):
		return _step_t >= float(tp.get("at"))
	if tp.has("when"):
		return _until_met(tp.get("when"))
	return true


## {"axis": "z", "gte": 10.0, "space": "course"} or "lte". Compares the player position in that space.
func _until_met(c: Variant) -> bool:
	if not (c is Dictionary) or _player == null:
		return false
	var d: Dictionary = c
	var pos := _player.global_position
	if str(d.get("space", "world")) == "course" and _course != null:
		pos = _course.global_transform.affine_inverse() * pos
	var axis := str(d.get("axis", "z"))
	var v := pos.z
	if axis == "x":
		v = pos.x
	elif axis == "y":
		v = pos.y
	if d.has("gte"):
		return v >= float(d.get("gte"))
	if d.has("lte"):
		return v <= float(d.get("lte"))
	return false


func _shot(label: String) -> void:
	var tex := get_viewport().get_texture()
	if tex == null:
		_notes.append("shot " + label + " failed: no viewport texture")
		return
	var img := tex.get_image()
	if img == null or img.is_empty():
		_notes.append("shot " + label + " failed: empty image")
		return
	var path := _out.path_join(label + ".png")
	if img.save_png(path) == OK:
		_shots.append(label + ".png")
	_mark("shot " + label)


func _mark(label: String) -> void:
	var p := _player.global_position if _player != null else Vector3.ZERO
	var gun := get_tree().get_first_node_in_group("gun")
	var ammo := -1
	if gun != null and "ammo" in gun:
		ammo = int(gun.get("ammo"))
	var tab := get_tree().get_first_node_in_group("wrist_tablet")
	var raised := tab != null and "raised" in tab and bool(tab.get("raised"))
	var state := {}
	if _player != null and _player.has_method("get_anim_state"):
		state = _player.call("get_anim_state")
	_marks.append({"t": snappedf(_t, 0.01), "name": label, "pos": [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)],
		"ammo": ammo, "tablet_raised": raised, "speed": snappedf(float(state.get("speed", 0.0)), 0.01)})
	print("REPLAY mark ", label, " t=", snappedf(_t, 0.01), " pos=", p, " ammo=", ammo, " tablet=", raised)


func _bots(per_team: int) -> void:
	var bm := get_tree().get_first_node_in_group("bot_manager")
	if bm == null or not bm.has_method("start_match"):
		_notes.append("bots: no bot_manager in this build, skipped")
		return
	bm.call("start_match", per_team, "blue", 0.0)
	var arr: Variant = bm.get("bots")
	if arr is Array:
		_bots_seen = (arr as Array).size()
	_mark("bots spawned %d" % _bots_seen)


## Switches weapons when the build has a way to; the Godot port has only the carbine wired as of Dec 14 2026.
func _weapon(id: String) -> void:
	var gun := get_tree().get_first_node_in_group("gun")
	for m in ["equip_weapon", "switch_weapon", "set_weapon", "select_weapon"]:
		if gun != null and gun.has_method(m):
			gun.call(m, id)
			_mark("weapon " + id + " via " + m)
			return
	var slot := {"carbine": "weapon_1", "pistol": "weapon_2"}
	var act := str(slot.get(id, ""))
	if act != "" and InputMap.has_action(act):
		_tap(act)
		_mark("weapon " + id + " via " + act)
		return
	_notes.append("weapon " + id + ": no weapon switch in this build, skipped")


## Gauntlet judge camera (KINETIC Pipeline, Dec 14 2026): a free Camera3D at an exact world position and look-at with a
## vertical FOV, as in docs/kb/specs/hub-judge-angles.md. {"do": "cam", "pos": [x,y,z], "look_at": [x,y,z], "fov": 55}.
## {"do": "cam", "off": true} hands the view back to the player camera.
var _jcam: Camera3D = null
var _prev_cam: Camera3D = null


func _judge_cam(s: Dictionary) -> void:
	if bool(s.get("off", false)):
		if _jcam != null:
			_jcam.current = false
		if _prev_cam != null and is_instance_valid(_prev_cam):
			_prev_cam.current = true
		return
	if _jcam == null:
		_prev_cam = get_viewport().get_camera_3d()
		_jcam = Camera3D.new()
		_jcam.name = "GauntletJudgeCam"
		_jcam.near = 0.05
		_jcam.far = 600.0
		get_tree().current_scene.add_child(_jcam)
	var p := _to_world(s.get("pos", [0, 1.7, 0]), "world")
	var t := _to_world(s.get("look_at", [0, 1.5, -10]), "world")
	_jcam.global_position = p
	if p.distance_to(t) > 0.01:
		_jcam.look_at(t, Vector3.UP)
	_jcam.fov = float(s.get("fov", 80.0))
	_jcam.current = true
	_fps_skip = FPS_SKIP_AFTER_WARP


func _set_hud(on: bool) -> void:
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = on


func _raise_script_error() -> void:
	print("REPLAY injecting an error on purpose (--replay-inject-error)")
	var nothing: Variant = null
	nothing.call("replay_injected_error")


func _median(sorted: Array[float]) -> float:
	if sorted.is_empty():
		return 0.0
	return sorted[sorted.size() / 2]


func _finish(code: int, reason: String) -> void:
	if _finished:
		return
	_finished = true
	_release_all()
	var gun := get_tree().get_first_node_in_group("gun")
	var sorted: Array[float] = _frames.duplicate()
	sorted.sort()
	var med_ms := _median(sorted)
	var p95_ms := sorted[int(sorted.size() * 0.95)] if not sorted.is_empty() else 0.0
	var rep := {
		"name": _name, "seed": _seed, "result_code": code, "reason": reason,
		"duration_s": snappedf(_t, 0.01), "wall_s": snappedf((Time.get_ticks_msec() - _start_ms) / 1000.0, 0.01),
		"steps_done": _i, "steps_total": _steps.size(),
		"fps_median": snappedf(1000.0 / med_ms, 0.1) if med_ms > 0.0 else 0.0,
		"fps_p5": snappedf(1000.0 / p95_ms, 0.1) if p95_ms > 0.0 else 0.0,
		"frame_ms_median": snappedf(med_ms, 0.01), "frame_ms_p95": snappedf(p95_ms, 0.01), "frames": sorted.size(),
		"stuck": _stuck, "distance_m": snappedf(_distance, 0.1), "events": _events, "marks": _marks,
		"shots": _shots, "notes": _notes, "bots_seen": _bots_seen,
		"gpu": RenderingServer.get_video_adapter_name(), "trace": _trace,
		"inject_error": _inject,
	}
	var f := FileAccess.open(_out.path_join("replay.json"), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(rep, " "))
		f.close()
	print("REPLAY END code=", code, " fps_median=", rep["fps_median"], " duration=", rep["duration_s"], " ", reason)
	get_tree().quit(code)
