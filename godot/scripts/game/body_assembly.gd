extends Node
## KINETIC body assembly (D32). Joins group "body_assembly". Builds soldiers and weapons out of light and takes them
## apart again: each mesh under the node gets a temporary material (shaders/body_assembly.gdshader) where a fill line
## sweeps up the body, solid below and glowing wire outline above; the D15 nanobot particles fly alongside. When a run
## ends the original materials come back exactly as they were.
##   assemble(node, seconds = ASSEMBLY_TIME)        wire outline fills to solid
##   disassemble(node, seconds = DISASSEMBLY_TIME)  solid drains to wire, then the node is hidden
##   swap_loadout(soldier, new_weapon)              disassembles the held weapon (meta "weapon"), frees it, puts
##                                                  new_weapon in its place and assembles it
##   spawn_in(soldier)                              the respawn effect for bots
##   is_running(node), active_count(), step(delta)  (step is called from _process; tests call it directly)
## signals assembly_finished(node) after every run, assemble or disassemble; disassembled(node) after a disassemble.
## anim_reactions.gd (D29) calls disassemble(soldier) on the body at the end of a death.
## Wiring: PARTS entry "res://scripts/game/body_assembly.gd".

signal assembly_finished(node: Node3D)
signal disassembled(node: Node3D)

const DuetAnimTuning = preload("res://scripts/game/duet_anim_tuning.gd")
const NanobotAssembly = preload("res://scripts/fx/nanobot_assembly.gd")
const SHADER_PATH := "res://shaders/body_assembly.gdshader"

## Turn off for silent runs (tests): no nanobot particles.
var particles := DuetAnimTuning.ASSEMBLY_PARTICLES
var _runs: Array[Dictionary] = []
var _shader: Shader = null


func _init() -> void:
	name = "BodyAssembly"
	add_to_group("body_assembly")


func _process(delta: float) -> void:
	step(delta)


func assemble(node: Node3D, seconds: float = DuetAnimTuning.ASSEMBLY_TIME) -> void:
	_start(node, seconds, false, null)


func disassemble(node: Node3D, seconds: float = DuetAnimTuning.DISASSEMBLY_TIME) -> void:
	_start(node, seconds, true, null)


func spawn_in(soldier: Node3D) -> void:
	_start(soldier, DuetAnimTuning.ASSEMBLY_SPAWN_TIME, false, null)


## Takes the soldier's held weapon apart, then builds new_weapon in its hand. Without a held weapon new_weapon goes
## straight under the soldier.
func swap_loadout(soldier: Node3D, new_weapon: Node3D) -> void:
	if soldier == null or new_weapon == null:
		return
	var old: Node3D = null
	if soldier.has_meta("weapon"):
		var w: Variant = soldier.get_meta("weapon")
		if w is Node3D and is_instance_valid(w):
			old = w
	if old == null or old == new_weapon:
		_place_weapon(soldier, null, new_weapon)
		assemble(new_weapon, DuetAnimTuning.ASSEMBLY_SWAP_IN)
		return
	_start(old, DuetAnimTuning.ASSEMBLY_SWAP_OUT, true, {"soldier": soldier, "new": new_weapon})


func is_running(node: Node3D) -> bool:
	for r in _runs:
		if r["node"] == node:
			return true
	return false


func active_count() -> int:
	return _runs.size()


func _start(node: Node3D, seconds: float, reverse: bool, swap: Variant) -> void:
	if node == null or not is_instance_valid(node):
		return
	for r in _runs.duplicate():
		if r["node"] == node:
			_restore(r)
			_runs.erase(r)
	var run := {"node": node, "len": maxf(seconds, 0.001), "t": 0.0, "reverse": reverse, "swap": swap,
			"saved": [], "mats": []}
	_swap_in(run)
	node.visible = true
	_runs.append(run)
	_apply(run, 0.0)
	if particles and node.is_inside_tree():
		NanobotAssembly.particles(node, seconds, DuetAnimTuning.ASSEMBLY_COLOR, reverse)


## Stores each mesh's material_override and puts an assembly material on it (one per mesh, the original's albedo,
## roughness and metallic copied in when it is a BaseMaterial3D).
func _swap_in(run: Dictionary) -> void:
	if _shader == null:
		_shader = load(SHADER_PATH) as Shader
	var node: Node3D = run["node"]
	var meshes: Array[Node] = []
	if node is MeshInstance3D:
		meshes.append(node)
	meshes.append_array(node.find_children("*", "MeshInstance3D", true, false))
	for m in meshes:
		var mi := m as MeshInstance3D
		var src: Material = mi.material_override
		if src == null and mi.mesh != null and mi.mesh.get_surface_count() > 0:
			src = mi.get_active_material(0)
		var sm := ShaderMaterial.new()
		sm.shader = _shader
		if src is BaseMaterial3D:
			var b := src as BaseMaterial3D
			sm.set_shader_parameter("albedo", b.albedo_color)
			sm.set_shader_parameter("roughness", b.roughness)
			sm.set_shader_parameter("metallic", b.metallic)
		sm.set_shader_parameter("wire_color", DuetAnimTuning.ASSEMBLY_COLOR)
		sm.set_shader_parameter("glow", DuetAnimTuning.ASSEMBLY_GLOW)
		sm.set_shader_parameter("band", DuetAnimTuning.ASSEMBLY_BAND)
		sm.set_shader_parameter("density", DuetAnimTuning.ASSEMBLY_WIRE_DENSITY)
		sm.set_shader_parameter("width", DuetAnimTuning.ASSEMBLY_WIRE_WIDTH)
		(run["saved"] as Array).append([mi, mi.material_override])
		(run["mats"] as Array).append(sm)
		mi.material_override = sm


func _restore(run: Dictionary) -> void:
	for pair in run["saved"]:
		var mi: Variant = pair[0]
		if is_instance_valid(mi):
			(mi as MeshInstance3D).material_override = pair[1]


## Height range of the node's meshes in world space (y), for the fill line.
static func height_range(node: Node3D) -> Vector2:
	var lo := INF
	var hi := -INF
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for m in meshes:
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var box := mi.global_transform * mi.get_aabb() if mi.is_inside_tree() else mi.transform * mi.get_aabb()
		lo = minf(lo, box.position.y)
		hi = maxf(hi, box.end.y)
	if lo > hi:
		return Vector2(0.0, 1.0)
	return Vector2(lo, hi)


func _apply(run: Dictionary, k: float) -> void:
	var fill := 1.0 - k if bool(run["reverse"]) else k
	var hr := height_range(run["node"])
	for sm in run["mats"]:
		var m := sm as ShaderMaterial
		m.set_shader_parameter("fill", fill)
		m.set_shader_parameter("min_y", hr.x)
		m.set_shader_parameter("max_y", hr.y)
	run["fill"] = fill


## Fill of the run on node (0 to 1), or -1 when none runs.
func fill_of(node: Node3D) -> float:
	for r in _runs:
		if r["node"] == node:
			return float(r.get("fill", 0.0))
	return -1.0


func step(delta: float) -> void:
	for run in _runs.duplicate():
		var node: Variant = run["node"]
		if not is_instance_valid(node):
			_runs.erase(run)
			continue
		run["t"] = float(run["t"]) + delta
		var k := clampf(float(run["t"]) / float(run["len"]), 0.0, 1.0)
		_apply(run, k)
		if k >= 1.0:
			_runs.erase(run)
			_finish(run)


func _finish(run: Dictionary) -> void:
	_restore(run)
	var node: Node3D = run["node"]
	if bool(run["reverse"]):
		node.visible = false
	assembly_finished.emit(node)
	if bool(run["reverse"]):
		disassembled.emit(node)
	var swap: Variant = run["swap"]
	if swap is Dictionary:
		var soldier: Node3D = swap["soldier"]
		var nw: Node3D = swap["new"]
		if is_instance_valid(soldier) and is_instance_valid(nw):
			_place_weapon(soldier, node, nw)
			if node.get_parent() != null:
				node.get_parent().remove_child(node)
			node.queue_free()
			assemble(nw, DuetAnimTuning.ASSEMBLY_SWAP_IN)


## Puts new_weapon where old sat (same parent and transform), else under the soldier, and points meta "weapon" at it.
static func _place_weapon(soldier: Node3D, old: Node3D, nw: Node3D) -> void:
	if nw.get_parent() == null:
		if old != null and old.get_parent() != null:
			old.get_parent().add_child(nw)
			nw.transform = old.transform
		else:
			soldier.add_child(nw)
	soldier.set_meta("weapon", nw)


func _exit_tree() -> void:
	for r in _runs:
		_restore(r)
		if bool(r["reverse"]) and is_instance_valid(r["node"]):
			(r["node"] as Node3D).visible = false
	_runs.clear()
