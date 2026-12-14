## Child of a Node3D in the world; auto-finds StaticBody3D in group "wallrun" and adds emissive edge strips.
extends Node3D

var _strips: Array[MeshInstance3D] = []
var _energy: float = 2.5

func _ready() -> void:
	await get_tree().process_frame
	_build()

func refresh() -> void:
	for s in _strips:
		if is_instance_valid(s):
			s.queue_free()
	_strips.clear()
	_build()

func set_energy(v: float) -> void:
	_energy = v
	for s in _strips:
		if is_instance_valid(s):
			var m: Mesh = s.mesh
			if m is BoxMesh:
				var mat: StandardMaterial3D = m.surface_get_material(0)
				if mat:
					mat.emission_energy_multiplier = _energy

func _build() -> void:
	var walls: Array = get_tree().get_nodes_in_group("wallrun")
	for w in walls:
		if not (w is StaticBody3D):
			continue
		var sb: StaticBody3D = w
		var shape: BoxShape3D = _get_box(sb)
		if shape == null:
			continue
		var size: Vector3 = shape.size
		var x: float = sb.global_transform.origin.x
		var col: Color = _color_for_x(x)
		_add_strip(sb, size, col, Vector3(0.0, size.y * 0.5, 0.0))
		_add_strip(sb, size, col, Vector3(0.0, -size.y * 0.5, 0.0))

func _get_box(sb: StaticBody3D) -> BoxShape3D:
	for i in range(sb.get_child_count()):
		var c = sb.get_child(i)
		if c is CollisionShape3D:
			var cs: CollisionShape3D = c
			if cs.shape is BoxShape3D:
				return cs.shape
	return null

func _color_for_x(x: float) -> Color:
	if x < -8.0:
		return Color(1.0, 0.16, 0.23)
	elif x > 8.0:
		return Color(0.16, 0.48, 1.0)
	return Color(0.9, 0.95, 1.0)

func _add_strip(sb: StaticBody3D, size: Vector3, col: Color, local_off: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(size.x + 0.12, 0.06, size.z + 0.12)
	var mat := StandardMaterial3D.new()
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = _energy
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.material = mat
	mi.mesh = bm
	mi.global_transform = sb.global_transform * Transform3D(Basis.IDENTITY, local_off)
	add_child(mi)
	_strips.append(mi)
