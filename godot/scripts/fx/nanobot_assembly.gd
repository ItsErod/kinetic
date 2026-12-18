extends Node3D
## KINETIC nanobot assembly: a swarm of small glowing particles flies in and builds a mesh over 1.5 s, then the
## real mesh fades in. Used for weapon and armor swaps. disassemble() runs it backwards and hides the mesh.
## Wiring: no autoload needed. Call the static helper from anywhere:
##   NanobotAssembly.assemble(weapon_node)          (builds weapon_node, effect frees itself when done)
##   NanobotAssembly.disassemble(old_armor_node)    (breaks it apart and hides it)
## where NanobotAssembly = preload("res://scripts/fx/nanobot_assembly.gd"). Or add it as a child anywhere and
## call play(target, reverse). It joins group "nanobot_fx". target is any Node3D; every MeshInstance3D under it
## (itself included) gives the surface points. No assets: particles are a MultiMesh of tiny emissive boxes.

signal assembly_started(target: Node3D)
signal assembly_finished(target: Node3D)
signal disassembly_finished(target: Node3D)

const DEFAULT_COLOR := Color(0.35, 0.95, 1.0)

@export var duration := 1.5
@export var particle_count := 320
@export var particle_size := 0.014
## How far from the surface particles start (assemble) or end up (disassemble), in meters.
@export var scatter_radius := 0.6
## Part of the duration over which the real mesh fades in (or out), at the end of the run.
@export_range(0.05, 1.0) var reveal_portion := 0.3
@export var color := DEFAULT_COLOR
@export var energy := 4.0
## Free this node when the run ends.
@export var free_when_done := true
## Drive the effect from _process. Turn off to call tick() yourself (tests do).
@export var auto_tick := true
@export var rng_seed := 0
## Show, hide and fade the target itself. Turn off to play the particles only (D32 body_assembly fades the target
## with its own material).
@export var drive_target := true

var target: Node3D
var reverse := false
var running := false
var elapsed := 0.0

var _mmi: MultiMeshInstance3D
var _surface: PackedVector3Array = []
var _scatter: PackedVector3Array = []
var _delay: PackedFloat32Array = []
var _meshes: Array[GeometryInstance3D] = []
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	add_to_group("nanobot_fx")


## Builds target out of particles. The effect is added next to target and returns so callers can connect signals.
static func assemble(node: Node3D, seconds: float = 1.5, tint: Color = DEFAULT_COLOR) -> Node3D:
	return _spawn(node, seconds, tint, false)


## Particles only, the target is left alone (D32 body_assembly does its own reveal).
static func particles(node: Node3D, seconds: float, tint: Color = DEFAULT_COLOR, backwards: bool = false) -> Node3D:
	return _spawn(node, seconds, tint, backwards, true)


## Breaks target apart into particles and hides it at the end.
static func disassemble(node: Node3D, seconds: float = 1.5, tint: Color = DEFAULT_COLOR) -> Node3D:
	return _spawn(node, seconds, tint, true)


static func _spawn(node: Node3D, seconds: float, tint: Color, backwards: bool, particles_only: bool = false) -> Node3D:
	if node == null or not is_instance_valid(node):
		return null
	var fx: Node3D = load("res://scripts/fx/nanobot_assembly.gd").new()
	fx.set("drive_target", not particles_only)
	fx.set("duration", seconds)
	fx.set("color", tint)
	var host: Node = node.get_parent() if node.get_parent() != null else node
	host.add_child(fx)
	fx.call("play", node, backwards)
	return fx


## Starts the effect on target. Returns false when target is missing.
func play(node: Node3D, backwards: bool = false) -> bool:
	if node == null or not is_instance_valid(node):
		return false
	target = node
	reverse = backwards
	elapsed = 0.0
	running = true
	_rng.seed = rng_seed if rng_seed != 0 else randi()
	_collect_meshes()
	_sample_surface()
	_build_multimesh()
	if is_inside_tree() and target.is_inside_tree():
		global_transform = target.global_transform
	if drive_target:
		_set_target_fade(1.0 if not reverse else 0.0)
		target.visible = reverse
	assembly_started.emit(target)
	_apply(0.0)
	return true


## Fraction of the run done, 0 to 1.
func progress() -> float:
	return clampf(elapsed / maxf(duration, 0.001), 0.0, 1.0)


## Advances the effect. Public so tests and cutscenes can drive it frame by frame.
func tick(delta: float) -> void:
	if not running:
		return
	elapsed += delta
	if target != null and is_instance_valid(target) and target.is_inside_tree() and is_inside_tree():
		global_transform = target.global_transform
	var t := progress()
	_apply(t)
	if t >= 1.0:
		_finish()


func surface_points() -> PackedVector3Array:
	return _surface


func multimesh_instance() -> MultiMeshInstance3D:
	return _mmi


func _process(delta: float) -> void:
	if auto_tick:
		tick(delta)


func _apply(t: float) -> void:
	if _mmi == null:
		return
	var mm := _mmi.multimesh
	# Assemble: particles fly scatter -> surface, then shrink away as the mesh fades in.
	# Disassemble: the same timeline played backwards.
	var tt := 1.0 - t if reverse else t
	var fly_span := maxf(1.0 - reveal_portion, 0.05)
	for i in mm.instance_count:
		var d := _delay[i]
		var local := clampf((tt - d) / maxf(fly_span - d, 0.05), 0.0, 1.0)
		var e := 1.0 - pow(1.0 - local, 3.0)
		var swirl := Basis(Vector3.UP, (1.0 - e) * 2.5)
		var pos := _surface[i] + swirl * (_scatter[i] * (1.0 - e))
		var s := particle_size
		if tt > fly_span:
			s *= clampf(1.0 - (tt - fly_span) / maxf(reveal_portion, 0.001), 0.0, 1.0)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * maxf(s, 0.0001) / 0.01), pos))
	var reveal := clampf((tt - fly_span) / maxf(reveal_portion, 0.001), 0.0, 1.0)
	if drive_target and target != null and is_instance_valid(target):
		target.visible = reveal > 0.0
		_set_target_fade(1.0 - reveal)


func _finish() -> void:
	running = false
	if target != null and is_instance_valid(target):
		if drive_target:
			_set_target_fade(0.0)
			target.visible = not reverse
		if reverse:
			disassembly_finished.emit(target)
		else:
			assembly_finished.emit(target)
	if _mmi != null:
		_mmi.visible = false
	if free_when_done:
		queue_free()


func _collect_meshes() -> void:
	_meshes.clear()
	if target is GeometryInstance3D:
		_meshes.append(target)
	for c in target.find_children("*", "GeometryInstance3D", true, false):
		_meshes.append(c as GeometryInstance3D)


func _set_target_fade(alpha_out: float) -> void:
	for g in _meshes:
		if is_instance_valid(g):
			g.transparency = clampf(alpha_out, 0.0, 1.0)


func _sample_surface() -> void:
	_surface = PackedVector3Array()
	_scatter = PackedVector3Array()
	_delay = PackedFloat32Array()
	var faces := PackedVector3Array()
	var inv := target.global_transform.affine_inverse() if target.is_inside_tree() else Transform3D.IDENTITY
	for g in _meshes:
		var mi := g as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var to_target := Transform3D.IDENTITY
		if mi != target and mi.is_inside_tree() and target.is_inside_tree():
			to_target = inv * mi.global_transform
		elif mi != target:
			to_target = _relative_transform(mi)
		for p in mi.mesh.get_faces():
			faces.append(to_target * p)
	var areas := PackedFloat32Array()
	var total := 0.0
	for f in range(0, faces.size() - 2, 3):
		total += ((faces[f + 1] - faces[f]).cross(faces[f + 2] - faces[f])).length() * 0.5
		areas.append(total)
	var lo := INF
	var hi := -INF
	for i in particle_count:
		var p := Vector3.ZERO
		if total > 0.0:
			var pick := _rng.randf() * total
			var tri := areas.bsearch(pick)
			tri = mini(tri, areas.size() - 1) * 3
			var a := _rng.randf()
			var b := _rng.randf()
			if a + b > 1.0:
				a = 1.0 - a
				b = 1.0 - b
			p = faces[tri] + (faces[tri + 1] - faces[tri]) * a + (faces[tri + 2] - faces[tri]) * b
		else:
			p = _random_dir() * 0.15
		_surface.append(p)
		_scatter.append(_random_dir() * scatter_radius * _rng.randf_range(0.4, 1.0))
		lo = minf(lo, p.y)
		hi = maxf(hi, p.y)
	# Bottom first: particles lower on the mesh land earlier.
	var h := maxf(hi - lo, 0.0001)
	for p in _surface:
		_delay.append(clampf((p.y - lo) / h * 0.45 + _rng.randf_range(0.0, 0.1), 0.0, 0.6))


func _relative_transform(node: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node = node
	while n != null and n != target:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


func _random_dir() -> Vector3:
	var v := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1))
	return v.normalized() if v.length() > 0.001 else Vector3.UP


func _build_multimesh() -> void:
	if _mmi != null and is_instance_valid(_mmi):
		_mmi.queue_free()
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * 0.01
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	cube.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cube
	mm.instance_count = _surface.size()
	_mmi = MultiMeshInstance3D.new()
	_mmi.name = "Nanobots"
	_mmi.multimesh = mm
	_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mmi)
