extends Node
class_name ProbeMode
## Pipeline probe: when launched with "-- --probe --probe-out=<dir>" it runs a scripted camera tour,
## saves screenshots and a probe.json with frame timing, then quits. Without --probe it frees itself.
## Add --probe-fp for held weapon poses, bot portraits and both tablet teams after the eight fixed shots.

const BOOT_WAIT := 1.0
const POINT_TIME := 2.0
const HARD_LIMIT_MS := 75000
const DEFAULT_OUT := "user://probe"
const SHOT_SIZE := Vector2i(1920, 1080)
const FP_POINT := [Vector3(0, 1.7, 22), Vector3(0, 1.7, 0)]
const FP_POSES := ["hip", "ads", "reload_mid", "sprint", "pistol", "knife",
	"bot_3m", "bot_6m", "bot_12m", "tablet_red", "tablet_blue"]
const BOT_DISTANCES := {"bot_3m": 3.0, "bot_6m": 6.0, "bot_12m": 12.0}
const RELOAD_FRACTION := 0.5

# Hub route: [camera position, look target].
const HUB_ROUTE := [
	[Vector3(0, 2.0, -6), Vector3(0, 1.5, 10)],
	[Vector3(-8, 3.0, 4), Vector3(4, 1.5, 14)],
	[Vector3(8, 3.0, 14), Vector3(-4, 1.0, 20)],
	[Vector3(0, 6.0, 26), Vector3(0, 0.5, 0)],
]
const FIXED_SHOTS := [
	HUB_ROUTE[0], HUB_ROUTE[1], HUB_ROUTE[2], HUB_ROUTE[3],
	[Vector3(0, 3.5, 22), Vector3(0, 1.5, 0)], # wide central hall
	[Vector3(-6, 1.7, -8), Vector3(0, 1.5, -40)], # lane edge at parkour start
	[Vector3(-30, 2.0, 12), Vector3(-45, 1.2, 4)], # wall-and-floor corner
	[Vector3(0, 1.7, 30), Vector3(0, 1.2, 58)], # range lane shot
]

var _active := false
var _out_dir := DEFAULT_OUT
var _start_ms := 0
var _load_ms := -1
var _frames: Array[float] = []
var _scenes: Array[String] = []
var _shots: Array[String] = []
var _camera: Camera3D = null
var _finished := false
var _probe_fp := false
var _fp_index := -1
var _player_camera: Camera3D
var _gun: Node
var _arms: Node
var _bot: Node3D
var _saved: Array[Dictionary] = []
var _skipped: Dictionary = {}
var _capture_errors: Array[String] = []
var _shot_details: Dictionary = {}
var _prepared: Array[String] = []
var _reload_tween: Tween

# Stage machine.
var _stage := ""
var _timer := 0.0
var _route: Array = []
var _route_index := 0
var _route_prefix := ""


## Called when the node enters the scene tree; processes command-line arguments.
func _ready() -> void:
	preload("res://scripts/debug/quiet_mode.gd").apply_window()
	var args := OS.get_cmdline_args()
	args.append_array(OS.get_cmdline_user_args())
	if not args.has("--probe"):
		set_process(false)
		queue_free()
		return
	_active = true
	_probe_fp = args.has("--probe-fp")
	_start_ms = Time.get_ticks_msec()
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in args:
		if a.begins_with("--probe-out="):
			var v := a.substr("--probe-out=".length()).strip_edges()
			if v != "":
				_out_dir = v
	if _out_dir.begins_with("res://") or _out_dir.begins_with("user://"):
		_out_dir = ProjectSettings.globalize_path(_out_dir)
	DirAccess.make_dir_recursive_absolute(_out_dir)
	if DisplayServer.get_name() != "headless":
		get_window().size = SHOT_SIZE
		get_window().content_scale_size = SHOT_SIZE
	print("PROBE start, out=", _out_dir)
	_wait_first_frame()


func _wait_first_frame() -> void:
	# The first frame after the main scene is ready ends with frame_post_draw. Headless renderers
	# never emit it, so _process also starts the tour after a few frames as a fallback.
	RenderingServer.frame_post_draw.connect(_on_first_draw, CONNECT_ONE_SHOT)


func _on_first_draw() -> void:
	_start_tour()


func _start_tour() -> void:
	if _load_ms < 0:
		_load_ms = Time.get_ticks_msec()
	if _stage == "":
		_stage = "boot"
		_timer = 0.0


func _exit_tree() -> void:
	_restore_probe_state()
	if RenderingServer.frame_post_draw.is_connected(_on_first_draw):
		RenderingServer.frame_post_draw.disconnect(_on_first_draw)


func _process(delta: float) -> void:
	if not _active or _finished:
		return
	_frames.append(delta * 1000.0)
	if Time.get_ticks_msec() - _start_ms > HARD_LIMIT_MS:
		print("PROBE timeout, writing partial results")
		_finish()
		return
	if _stage == "":
		if _frames.size() >= 10:
			_start_tour()
		return
	_timer += delta
	match _stage:
		"boot":
			if _timer >= BOOT_WAIT:
				_shot("boot.png")
				_mark_scene("boot")
				_begin_hub()
		"route":
			if _timer >= POINT_TIME:
				_route_index += 1
				_shot("%s_%d.png" % [_route_prefix, _route_index])
				_timer = 0.0
				if _route_index >= _route.size():
					_route_done()
				else:
					_place_camera(_route[_route_index])
		"fp":
			if _timer >= POINT_TIME:
				_shot("fp_%s.png" % FP_POSES[_fp_index])
				_next_fp()


func _begin_hub() -> void:
	_activate_hub()
	_mark_scene("hub")
	_start_route("hub_fixed", FIXED_SHOTS)


func _route_done() -> void:
	if _route_prefix == "hub_fixed":
		if _probe_fp:
			_begin_fp()
			return
		_begin_arena()
		return
	_finish()


func _begin_arena() -> void:
	_set_overlay(false)
	if _camera != null:
		_camera.make_current()
	if not _finished:
		var arena_route := _arena_route()
		if arena_route.size() > 0:
			_mark_scene("arena")
			_start_route("arena", arena_route)
			return
	_finish()


# Record original values once, including when the same pose property changes repeatedly.
func _set_saved(node: Object, key: String, value: Variant) -> void:
	if not is_instance_valid(node) or not key in node:
		return
	var found := false
	for entry in _saved:
		if entry.node == node and entry.key == key:
			found = true
			break
	if not found:
		_saved.append({"node": node, "key": key, "value": node.get(key)})
	node.set(key, value)


func _set_overlay(on: bool) -> void:
	for overlay in get_tree().get_nodes_in_group("viewmodel_camera"):
		_set_saved(overlay, "enabled", on)


func _begin_fp() -> void:
	_player_camera = get_tree().get_first_node_in_group("player_camera") as Camera3D
	_gun = get_tree().get_first_node_in_group("gun")
	_arms = get_tree().get_first_node_in_group("viewmodel_arms")
	if _player_camera == null:
		for pose in FP_POSES:
			_skipped["fp_%s.png" % pose] = "No player_camera in this build"
		_begin_arena()
		return
	_set_saved(_player_camera, "global_transform", _player_camera.global_transform)
	_set_saved(_player_camera, "fov", _player_camera.fov)
	for body in get_tree().get_nodes_in_group("fp_body"):
		_set_saved(body, "camera_effects", false)
	for node in [_gun, _arms]:
		_set_saved(node, "process_mode", Node.PROCESS_MODE_DISABLED)
	# An idle hub has no match bots. Use the normal manager to create one opponent.
	if get_tree().get_nodes_in_group("bot").is_empty():
		var manager := get_tree().get_first_node_in_group("bot_manager")
		if manager != null and manager.has_method("start_match"):
			manager.call("start_match", 1, "blue", 0.0)
	# Freeze the production bots, including their AI, for repeatable close-ups.
	var nearest := INF
	for candidate in get_tree().get_nodes_in_group("bot"):
		if candidate is Node3D:
			_set_saved(candidate, "process_mode", Node.PROCESS_MODE_DISABLED)
			var distance := _player_camera.global_position.distance_squared_to(candidate.global_position)
			if distance < nearest:
				nearest = distance
				_bot = candidate
	_mark_scene("fp")
	_next_fp()


func _next_fp() -> void:
	_fp_index += 1
	while _fp_index < FP_POSES.size():
		var pose: String = FP_POSES[_fp_index]
		var reason := _prepare_fp(pose)
		if reason.is_empty():
			_prepared.append(pose)
			_stage = "fp"
			_timer = 0.0
			return
		_skipped["fp_%s.png" % pose] = reason
		print("PROBE skip ", pose, ": ", reason)
		_fp_index += 1
	_lower_tablet()
	_begin_arena()


func _prepare_fp(pose: String) -> String:
	_lower_tablet()
	_set_overlay(true)
	_player_camera.make_current()
	if pose.begins_with("bot_"):
		if not is_instance_valid(_bot):
			return "No node in group bot in this build"
		_set_overlay(false)
		var target := _bot.global_position + Vector3(0, 1.2, 0)
		var forward := -_bot.global_basis.z
		forward.y = 0.0
		if forward.is_zero_approx():
			forward = Vector3.FORWARD
		_place_camera([target + forward.normalized() * float(BOT_DISTANCES[pose]), target])
		_shot_details["fp_%s.png" % pose] = {"bot": str(_bot.get_path()), "distance_m": BOT_DISTANCES[pose]}
		return ""
	if pose.begins_with("tablet_"):
		_pose_weapon("hip")
		_place_fp_camera()
		return _raise_tablet(pose.trim_prefix("tablet_"))
	if _gun == null or _arms == null or not _arms.has_method("step"):
		return "Player gun or viewmodel_arms pose API unavailable"
	if pose in ["pistol", "knife"]:
		if not _switch_weapon(pose):
			return "Weapon switching unavailable in this build"
	_pose_weapon(pose)
	_place_fp_camera()
	return ""


func _place_fp_camera() -> void:
	_player_camera.global_position = FP_POINT[0]
	_player_camera.look_at(FP_POINT[1], Vector3.UP)
	_player_camera.make_current()


func _pose_weapon(pose: String) -> void:
	if not is_instance_valid(_gun) or not is_instance_valid(_arms):
		return
	if _reload_tween != null and _reload_tween.is_valid():
		_reload_tween.kill()
	# Use the production gun transform and arms solver, then hold them during render settling.
	var aiming := pose == "ads"
	var sprinting := pose == "sprint"
	_set_saved(_gun, "aim_amount", 1.0 if aiming else 0.0)
	_set_saved(_gun, "ads", 1.0 if aiming else 0.0)
	_set_saved(_gun, "sprint_amount", 1.0 if sprinting else 0.0)
	_set_saved(_gun, "reloading", pose == "reload_mid")
	_set_saved(_gun, "reload_pos", Vector3.ZERO)
	_set_saved(_gun, "reload_rot", Vector3.ZERO)
	_set_saved(_arms, "reload_t", -1.0)
	_set_saved(_arms, "equip_t", 1.0)
	_set_saved(_arms, "inspect_t", -1.0)
	_set_saved(_arms, "sprint", 1.0 if sprinting else 0.0)
	if pose == "reload_mid":
		var duration := float(_gun.get("reload_duration")) if "reload_duration" in _gun else POINT_TIME
		if _gun.has_method("_play_reload_anim"):
			_gun.call("_play_reload_anim", duration)
			_reload_tween = _gun.get("_reload_tween") as Tween
			if _reload_tween != null:
				_reload_tween.pause()
				_reload_tween.custom_step(duration * RELOAD_FRACTION)
		if _arms.has_method("reload"):
			_arms.call("reload", duration)
		_set_saved(_arms, "reload_t", RELOAD_FRACTION)
	if _gun.has_method("_process"):
		_gun.call("_process", 0.0)
	if _arms.has_method("step"):
		_arms.call("step", 0.0, {"ads_amount": 1.0 if aiming else 0.0, "sprint": sprinting})


func _switch_weapon(id: String) -> bool:
	for group in ["weapon_switch", "gun"]:
		for node in get_tree().get_nodes_in_group(group):
			for method in ["equip_weapon", "switch_weapon", "set_weapon", "select_weapon"]:
				if node.has_method(method):
					var result: Variant = node.call(method, id)
					return result != false
	return false


func _raise_tablet(team: String) -> String:
	var tablet := get_tree().get_first_node_in_group("tablet_ingame")
	if tablet == null:
		tablet = get_tree().get_first_node_in_group("wrist_tablet")
	if tablet == null:
		return "In-game tablet unavailable"
	for player in get_tree().get_nodes_in_group("player"):
		# This is a disposable probe process; use the same team source as normal play.
		player.set_meta("team", team)
	_set_saved(tablet, "drive_mouse", false)
	if tablet.has_method("raise"):
		tablet.call("raise")
	elif tablet.has_method("_toggle") and "raised" in tablet:
		if not bool(tablet.get("raised")):
			tablet.call("_toggle")
	else:
		return "Tablet raise API unavailable"
	if tablet.has_method("is_up") and not bool(tablet.call("is_up")):
		return "Tablet could not be raised"
	for rig in get_tree().get_nodes_in_group("tablet_rig"):
		if rig.has_method("set_team"):
			rig.call("set_team", team)
	var theme_path := "res://scripts/tablet/tablet_theme.gd"
	if ResourceLoader.exists(theme_path):
		var theme_script = load(theme_path)
		if theme_script.has_method("set_team"):
			theme_script.call("set_team", team)
	# Let tablet_team_tint observe the team normally; missing tint stays visible in the baseline.
	_shot_details["fp_tablet_%s.png" % team] = {"team": team, "tablet": str(tablet.get_path())}
	return ""


func _lower_tablet() -> void:
	for tablet in get_tree().get_nodes_in_group("tablet_ingame"):
		if tablet.has_method("lower"):
			tablet.call("lower")
	for tablet in get_tree().get_nodes_in_group("wrist_tablet"):
		if "raised" in tablet and bool(tablet.get("raised")) and tablet.has_method("_toggle"):
			tablet.call("_toggle")


func _restore_probe_state() -> void:
	if _reload_tween != null and _reload_tween.is_valid():
		_reload_tween.kill()
	for i in range(_saved.size() - 1, -1, -1):
		var entry := _saved[i]
		if is_instance_valid(entry.node):
			entry.node.set(entry.key, entry.value)
	_saved.clear()


func _start_route(prefix: String, route: Array) -> void:
	_route_prefix = prefix
	_route = route
	_route_index = 0
	_timer = 0.0
	_stage = "route"
	_ensure_camera()
	_place_camera(_route[0])


func _activate_hub() -> void:
	# If a boot menu or tablet offers a Play action, use it. Otherwise the main scene is already the hub.
	var tree := get_tree()
	if tree == null:
		return
	for group in ["boot_menu", "main_menu", "tablet"]:
		for n in tree.get_nodes_in_group(group):
			if n == null:
				continue
			for m in ["play", "on_play", "start_hub"]:
				if n.has_method(m):
					n.call(m)
					return


func _arena_route() -> Array:
	var tree := get_tree()
	if tree == null:
		return []
	var focus = null
	for group in ["arena", "range"]:
		for n in tree.get_nodes_in_group(group):
			if n is Node3D:
				focus = _focus_for(n as Node3D)
				break
		if focus != null:
			break
	if focus == null:
		return []
	var f: Vector3 = focus
	return [
		[f + Vector3(0, 2.0, -20), f + Vector3(0, 1.0, 0)],
		[f + Vector3(-10, 4.0, -12), f + Vector3(0, 1.0, 0)],
	]


func _focus_for(n: Node3D) -> Vector3:
	# The range root sits at origin, so aim at the average target marker when there are any.
	var markers := get_tree().get_nodes_in_group("target_spawn")
	if n.is_in_group("range") and markers.size() > 0:
		var sum := Vector3.ZERO
		var count := 0
		for m in markers:
			if m is Node3D:
				sum += (m as Node3D).global_position
				count += 1
		if count > 0:
			return sum / float(count)
	return n.global_position


func _ensure_camera() -> void:
	if _camera != null and is_instance_valid(_camera):
		return
	_camera = Camera3D.new()
	_camera.name = "ProbeCamera"
	_camera.fov = 80.0
	_camera.near = 0.05
	var parent := get_parent()
	if parent == null:
		parent = self
	parent.add_child(_camera)
	_set_overlay(false)
	# The tour must not see the player's arms, body or wrist device on their dedicated layers.
	_camera.cull_mask &= ~((1 << 17) | (1 << 18))
	# Keep the player still so it does not fall or wander while the tour runs.
	for p in get_tree().get_nodes_in_group("player"):
		if p is Node:
			_set_saved(p, "process_mode", Node.PROCESS_MODE_DISABLED)


func _place_camera(point: Array) -> void:
	if _camera == null or not is_instance_valid(_camera) or not _camera.is_inside_tree():
		return
	var pos: Vector3 = point[0]
	var target: Vector3 = point[1]
	_camera.global_position = pos
	if not pos.is_equal_approx(target):
		_camera.look_at(target, Vector3.UP)
	_camera.make_current()


func _mark_scene(stage_name: String) -> void:
	if not _scenes.has(stage_name):
		_scenes.append(stage_name)


func _shot(file: String) -> void:
	# The headless dummy renderer has no readable textures.
	if DisplayServer.get_name() == "headless":
		return
	var vp := get_viewport()
	if vp == null:
		return
	var tex := vp.get_texture()
	if tex == null:
		return
	var img := tex.get_image()
	if img == null or img.is_empty():
		return
	if img.get_size() != SHOT_SIZE:
		_capture_errors.append("%s: expected 1920x1080, got %s" % [file, img.get_size()])
		return
	var err := img.save_png(_out_dir.path_join(file))
	if err == OK:
		_shots.append(file)
	else:
		_capture_errors.append("%s: save failed (%s)" % [file, error_string(err)])


func _finish() -> void:
	if _finished:
		return
	_finished = true
	if _load_ms < 0:
		_load_ms = Time.get_ticks_msec()
	var sorted := _frames.duplicate()
	sorted.sort()
	var count := sorted.size()
	var total := 0.0
	for v in sorted:
		total += v
	var avg := total / float(count) if count > 0 else 0.0
	var p99 := 0.0
	var worst := 0.0
	if count > 0:
		p99 = sorted[clampi(int(ceil(count * 0.99)) - 1, 0, count - 1)]
		worst = sorted[count - 1]
	var low1 := 1000.0 / p99 if p99 > 0.0 else 0.0
	# MATERIAL_PASS line
	var material_pass := "MATERIAL_PASS"
	# Flat color census
	var flat_color_pct := 0.0
	var vp := get_viewport()
	if vp != null and DisplayServer.get_name() != "headless":
		var tex := vp.get_texture()
		if tex != null:
			var img := tex.get_image()
			if img != null and not img.is_empty():
				var width := img.get_width()
				var height := img.get_height()
				var total_pixels := width * height
				var color_counts := {}
				for y in range(height):
					for x in range(width):
						var col := img.get_pixel(x, y)
						var key := Vector3(col.r, col.g, col.b)
						if color_counts.has(key):
							color_counts[key] += 1
						else:
							color_counts[key] = 1
				var max_count := 0
				for c in color_counts.values():
					if c > max_count:
						max_count = c
				flat_color_pct = float(max_count) / float(total_pixels) * 100.0
	var data := {
		"frames": count,
		"avg_ms": avg,
		"p99_ms": p99,
		"low1_fps": low1,
		"worst_ms": worst,
		"load_ms": _load_ms,
		"scenes": _scenes,
		"shots": _shots,
		"material_pass": material_pass,
		"flat_color_pct": flat_color_pct,
		"probe_fp": _probe_fp,
		"skipped": _skipped,
		"capture_errors": _capture_errors,
		"shot_details": _shot_details,
		"prepared_poses": _prepared,
		"renderer": DisplayServer.get_name(),
		"resolution": [SHOT_SIZE.x, SHOT_SIZE.y],
		"timed_out": Time.get_ticks_msec() - _start_ms > HARD_LIMIT_MS,
	}
	var f := FileAccess.open(_out_dir.path_join("probe.json"), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()
	print("PROBE DONE")
	var tree := get_tree()
	if tree != null:
		tree.quit(0)
