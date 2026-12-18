## Autoload: VisualEffectsManager (group "game_events")
extends Node3D

signal effect_started(effect_id: String, pos: Vector3)
signal effect_ended(effect_id: String)

@export var intensity: float = 1.0
@export var duration: float = 1.5
@export var max_active: int = 64

var _active: Dictionary = {}
var _id_counter: int = 0

func _ready() -> void:
	add_to_group("game_events")

func spawn_sparks(pos: Vector3, dir: Vector3 = Vector3.UP, count: int = 8) -> String:
	var id := _new_id("sparks")
	var node := Node3D.new()
	node.name = "FX_" + id
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.8, 0.3, 1.0)
	mat.emission = Color(1.0, 0.7, 0.2, 1.0)
	mat.emission_energy_multiplier = 2.0 * intensity
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.02, 0.02, 0.02)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	node.add_child(mi)
	node.position = pos
	add_child(node)
	_active[id] = {"node": node, "dir": dir, "t": 0.0, "count": count}
	effect_started.emit(id, pos)
	return id

func spawn_dust(pos: Vector3, radius: float = 0.5) -> String:
	var id := _new_id("dust")
	var node := Node3D.new()
	node.name = "FX_" + id
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.6, 0.55, 0.5, 0.4 * intensity)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	node.add_child(mi)
	node.position = pos
	add_child(node)
	_active[id] = {"node": node, "t": 0.0, "radius": radius}
	effect_started.emit(id, pos)
	return id

func spawn_decal(pos: Vector3, normal: Vector3 = Vector3.UP, size: float = 0.4) -> String:
	var id := _new_id("decal")
	var node := Node3D.new()
	node.name = "FX_" + id
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.1, 0.1, 0.1, 0.7 * intensity)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(size, size)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	node.add_child(mi)
	node.position = pos
	node.look_at(pos + normal, Vector3.UP)
	add_child(node)
	_active[id] = {"node": node, "t": 0.0}
	effect_started.emit(id, pos)
	return id

func clear_all() -> void:
	for id in _active.keys():
		_end(id)

func _process(delta: float) -> void:
	for id in _active.keys():
		var e: Dictionary = _active[id]
		e["t"] = float(e["t"]) + delta
		if e["t"] >= duration:
			_end(id)

func _end(id: String) -> void:
	if not _active.has(id):
		return
	var e: Dictionary = _active[id]
	var node: Node = e["node"]
	if is_instance_valid(node):
		node.queue_free()
	_active.erase(id)
	effect_ended.emit(id)

func _new_id(prefix: String) -> String:
	_id_counter += 1
	return prefix + "_" + str(_id_counter)
