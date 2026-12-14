extends Node3D
## KINETIC ghost replay: records a body's transform at 20 Hz during a run, saves and loads it as JSON, and plays
## it back as a translucent capsule ghost.
## Wiring: add as a child of main (or of a run course). It joins group "ghost_replay".
## It records the first node in group "player" unless set_target() names another Node3D.
## With auto_record on, "run_started" and "run_finished" signals on nodes in group "game_events" start and
## stop recording. Saved ghosts live in user://ghosts/<name>.json.

signal recording_started()
signal recording_stopped(frame_count: int)
signal playback_started(frame_count: int)
signal playback_finished()

const HZ := 20.0
const STEP := 1.0 / HZ
const FORMAT_VERSION := 1
const GHOST_DIR := "user://ghosts"
## 20 minutes at 20 Hz. Recording stops by itself at this length.
const MAX_FRAMES := 24000

@export var ghost_color := Color(0.45, 0.9, 1.0, 0.35)
@export var ghost_height := 1.7
@export var ghost_radius := 0.35
@export var loop_playback := false
@export var auto_record := true
## True when the recorded body's origin is at its feet (as with the KINETIC player and range bots).
@export var feet_origin := true

var frames: Array[Transform3D] = []
var recording := false
var playing := false

var _target: Node3D
var _rec_accum := 0.0
var _play_time := 0.0
var _ghost: MeshInstance3D


func _init() -> void:
	add_to_group("ghost_replay")


func _ready() -> void:
	connect_game_events()
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)


func _physics_process(delta: float) -> void:
	tick(delta)


func connect_game_events() -> void:
	if not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group("game_events"):
		if n.has_signal("run_started") and not n.is_connected("run_started", _on_run_started):
			n.connect("run_started", _on_run_started)
		if n.has_signal("run_finished") and not n.is_connected("run_finished", _on_run_finished):
			n.connect("run_finished", _on_run_finished)


func set_target(node: Node3D) -> void:
	_target = node


func get_target() -> Node3D:
	if is_instance_valid(_target):
		return _target
	if is_inside_tree():
		var p := get_tree().get_first_node_in_group("player")
		if p is Node3D:
			return p
	return null


## Clears old frames and starts sampling the target. Records the first frame straight away.
func start_recording() -> bool:
	var t := get_target()
	if t == null:
		return false
	frames.clear()
	_rec_accum = 0.0
	recording = true
	frames.append(_sample(t))
	recording_started.emit()
	return true


func stop_recording() -> int:
	if not recording:
		return frames.size()
	recording = false
	recording_stopped.emit(frames.size())
	return frames.size()


func duration() -> float:
	return maxf(0.0, (frames.size() - 1) * STEP)


## Starts playing the current frames with the ghost mesh. Needs at least one frame.
func play(from_seconds: float = 0.0) -> bool:
	if frames.is_empty():
		return false
	if recording:
		stop_recording()
	_ensure_ghost()
	_play_time = clampf(from_seconds, 0.0, duration())
	playing = true
	_ghost.visible = true
	_apply_ghost()
	playback_started.emit(frames.size())
	return true


func stop_playback() -> void:
	if not playing:
		return
	playing = false
	if _ghost:
		_ghost.visible = false
	playback_finished.emit()


## Interpolated transform at a time in seconds, clamped to the recording.
func sample_at(seconds: float) -> Transform3D:
	if frames.is_empty():
		return Transform3D.IDENTITY
	var f := clampf(seconds / STEP, 0.0, frames.size() - 1.0)
	var i := int(floor(f))
	if i >= frames.size() - 1:
		return frames[frames.size() - 1]
	var w := f - i
	var a := frames[i]
	var b := frames[i + 1]
	var q := a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), w)
	return Transform3D(Basis(q), a.origin.lerp(b.origin, w))


## Advances recording and playback. Called from _physics_process, public so tests can drive it.
func tick(delta: float) -> void:
	if delta <= 0.0:
		return
	if recording:
		var t := get_target()
		if t == null:
			stop_recording()
		else:
			_rec_accum += delta
			while _rec_accum >= STEP:
				_rec_accum -= STEP
				frames.append(_sample(t))
				if frames.size() >= MAX_FRAMES:
					stop_recording()
					break
	if playing:
		_play_time += delta
		if _play_time > duration():
			if loop_playback and duration() > 0.0:
				_play_time = fmod(_play_time, duration())
			else:
				_play_time = duration()
				_apply_ghost()
				stop_playback()
				return
		_apply_ghost()


func ghost_node() -> MeshInstance3D:
	return _ghost


## Saves the frames to user://ghosts/<name>.json (or a full user:// path ending in .json).
func save_ghost(ghost_name: String, meta: Dictionary = {}) -> bool:
	if frames.is_empty():
		return false
	var path := _path_for(ghost_name)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var rows: Array = []
	for xf in frames:
		var q := xf.basis.get_rotation_quaternion()
		rows.append([_r(xf.origin.x), _r(xf.origin.y), _r(xf.origin.z), _r(q.x), _r(q.y), _r(q.z), _r(q.w)])
	var data := {"version": FORMAT_VERSION, "hz": HZ, "meta": meta, "frames": rows}
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("GhostReplay: cannot write %s" % path)
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	return true


## Loads frames from a saved ghost. Returns false and keeps the current frames when the file is missing or bad.
func load_ghost(ghost_name: String) -> bool:
	var path := _path_for(ghost_name)
	if not FileAccess.file_exists(path):
		return false
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not (json.data is Dictionary):
		push_warning("GhostReplay: %s is not a ghost file" % path)
		return false
	var data: Dictionary = json.data
	if int(data.get("version", 0)) != FORMAT_VERSION or not (data.get("frames") is Array):
		push_warning("GhostReplay: %s has an unknown format" % path)
		return false
	var loaded: Array[Transform3D] = []
	for row in data["frames"]:
		if not (row is Array) or (row as Array).size() != 7:
			push_warning("GhostReplay: %s has a broken frame" % path)
			return false
		var q := Quaternion(float(row[3]), float(row[4]), float(row[5]), float(row[6]))
		q = q.normalized() if q.length_squared() > 0.0 else Quaternion.IDENTITY
		loaded.append(Transform3D(Basis(q), Vector3(float(row[0]), float(row[1]), float(row[2]))))
	if loaded.is_empty():
		return false
	if recording:
		stop_recording()
	frames = loaded
	return true


static func _path_for(ghost_name: String) -> String:
	if ghost_name.begins_with("user://") and ghost_name.ends_with(".json"):
		return ghost_name
	return "%s/%s.json" % [GHOST_DIR, ghost_name.validate_filename()]


static func _r(v: float) -> float:
	return snappedf(v, 0.0001)


func _sample(t: Node3D) -> Transform3D:
	var xf := t.global_transform if t.is_inside_tree() else t.transform
	return Transform3D(xf.basis.orthonormalized(), xf.origin)


func _apply_ghost() -> void:
	if _ghost == null:
		return
	var xf := sample_at(_play_time)
	if feet_origin:
		# The capsule mesh is centred, so lift it to stand on the recorded feet position.
		xf.origin += xf.basis.y * (ghost_height * 0.5)
	if _ghost.is_inside_tree():
		_ghost.global_transform = xf
	else:
		_ghost.transform = xf


func _ensure_ghost() -> void:
	if _ghost != null:
		return
	var mesh := CapsuleMesh.new()
	mesh.radius = ghost_radius
	mesh.height = ghost_height
	mesh.radial_segments = 8
	mesh.rings = 2
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = ghost_color
	mat.cull_mode = BaseMaterial3D.CULL_BACK
	mat.no_depth_test = false
	mesh.material = mat
	_ghost = MeshInstance3D.new()
	_ghost.name = "Ghost"
	_ghost.mesh = mesh
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Keep the ghost in world space so moving this node does not drag it around.
	_ghost.top_level = true
	add_child(_ghost)
	_ghost.visible = false


func _on_run_started(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
	if auto_record:
		start_recording()


func _on_run_finished(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
	if auto_record:
		stop_recording()


func _on_node_added(n: Node) -> void:
	# A game_events node may join its group in _ready, so check once it is ready.
	if n.is_node_ready():
		_check_new_node(n)
	else:
		n.ready.connect(_check_new_node.bind(n), CONNECT_ONE_SHOT)


func _check_new_node(n: Node) -> void:
	if is_instance_valid(n) and n.is_in_group("game_events"):
		connect_game_events()
