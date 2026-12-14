extends Node3D
## Child of the arena root; group "ao_blobs". Adds soft contact shadow decals under cover and hub props.

const MAX_DECALS := 80
const UPPER_FADE := 0.1
const LOWER_FADE := 0.4
const SCALE_FACTOR := 1.3

var _decals: Array[Decal] = []
var _built := false


func _ready() -> void:
	add_to_group("ao_blobs")
	await get_tree().process_frame
	await get_tree().process_frame
	rebuild()


func rebuild() -> void:
	for d in _decals:
		if is_instance_valid(d):
			d.queue_free()
	_decals.clear()
	_built = true

	var targets: Array[Node3D] = []
	for n in get_tree().get_nodes_in_group("cover"):
		if n is Node3D:
			targets.append(n)
	for n in get_tree().get_nodes_in_group("hub_structure"):
		if n is Node3D:
			targets.append(n)

	if targets.is_empty():
		return

	var origin := Vector3.ZERO
	var dists: Array[float] = []
	for i in targets.size():
		dists.append(targets[i].global_position.distance_to(origin))

	var order := _sorted_indices(dists)
	var count := mini(targets.size(), MAX_DECALS)
	for i in count:
		var body: Node3D = targets[order[i]]
		var decal := _make_decal(body)
		if decal != null:
			add_child(decal)
			_decals.append(decal)


func _sorted_indices(values: Array[float]) -> Array[int]:
	var idx: Array[int] = []
	for i in values.size():
		idx.append(i)
	idx.sort_custom(func(a: int, b: int) -> bool:
		return values[a] < values[b])
	return idx


func _make_decal(body: Node3D) -> Decal:
	var mesh: MeshInstance3D = _find_mesh(body)
	if mesh == null:
		return null

	var aabb := mesh.get_aabb()
	if aabb.size.x <= 0.0 or aabb.size.y <= 0.0 or aabb.size.z <= 0.0:
		return null

	var decal := Decal.new()
	decal.size = Vector3(aabb.size.x * SCALE_FACTOR, aabb.size.y * SCALE_FACTOR, aabb.size.z * SCALE_FACTOR)
	decal.upper_fade = UPPER_FADE
	decal.lower_fade = LOWER_FADE
	decal.tint = Color(0.0, 0.0, 0.0, 1.0)
	decal.texture_albedo = _make_radial_texture()
	decal.cull_mask = _cull_mask()
	decal.global_position = body.global_position + Vector3(0.0, aabb.position.y, 0.0)
	decal.rotation = body.rotation
	return decal


func _find_mesh(body: Node3D) -> MeshInstance3D:
	if body is MeshInstance3D:
		return body
	for child in body.get_children():
		if child is MeshInstance3D:
			return child
		for grand in child.get_children():
			if grand is MeshInstance3D:
				return grand
	return null


func _make_radial_texture() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.set_color(0, Color(0.0, 0.0, 0.0, 0.55))
	grad.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 128
	tex.height = 128
	return tex


func _cull_mask() -> int:
	var mask := 0xFFFFFFFF
	mask &= ~(1 << 19)
	mask &= ~(1 << 20)
	return mask
