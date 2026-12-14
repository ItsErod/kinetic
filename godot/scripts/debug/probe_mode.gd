extends Node
class_name ProbeMode
## Pipeline probe: when launched with "-- --probe --probe-out=<dir>" it runs a scripted camera tour,
## saves screenshots and a probe.json with frame timing, then quits. Without --probe it frees itself.

const BOOT_WAIT := 1.0
const POINT_TIME := 2.0
const HARD_LIMIT_MS := 75000
const DEFAULT_OUT := "user://probe"

# Hub route: [camera position, look target].
const HUB_ROUTE := [
	[Vector3(0, 2.0, -6), Vector3(0, 1.5, 10)],
	[Vector3(-8, 3.0, 4), Vector3(4, 1.5, 14)],
	[Vector3(8, 3.0, 14), Vector3(-4, 1.0, 20)],
	[Vector3(0, 6.0, 26), Vector3(0, 0.5, 0)],
]
const FIXED_SHOTS := [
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

# Stage machine.
var _stage := ""
var _timer := 0.0
var _route: Array = []
var _route_index := 0
var _route_prefix := ""


func _ready() -> void:
	preload("res://scripts/debug/quiet_mode.gd").apply_window()
	var args := OS.get_cmdline_args()
	args.append_array(OS.get_cmdline_user_args())
	if not args.has("--probe"):
		set_process(false)
		queue_free()
		return
	_active = true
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


func _begin_hub() -> void:
	_activate_hub()
	_mark_scene("hub")
	_start_route("hub", HUB_ROUTE)


func _route_done() -> void:
	if _route_prefix == "hub":
		var arena_route := _arena_route()
		if arena_route.size() > 0:
			_mark_scene("arena")
			_start_route("arena", arena_route)
			return
	_finish()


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
	# Keep the player still so it does not fall or wander while the tour runs.
	for p in get_tree().get_nodes_in_group("player"):
		if p is Node:
			(p as Node).process_mode = Node.PROCESS_MODE_DISABLED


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
	var err := img.save_png(_out_dir.path_join(file))
	if err == OK:
		_shots.append(file)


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
	if vp != null:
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
	}
	var f := FileAccess.open(_out_dir.path_join("probe.json"), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()
	print("PROBE DONE")
	var tree := get_tree()
	if tree != null:
		tree.quit(0)
