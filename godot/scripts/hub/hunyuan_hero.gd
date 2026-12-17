extends RefCounted
## Hub demo (Dec 14, Ethan 4:48 PM): one-off Hunyuan hero pieces. Raw first-pass shape.glb files are mirrored by the build
## into res://assets/local/models/hunyuan/ (git-ignored, never committed). When a file is missing, nothing changes and the
## code-built model stays. The code-built meshes are hidden, collision bodies are kept, so collisions match the old object.

const DIR := "res://assets/local/models/hunyuan/"


static func swap(model: Node3D, id: String, scale_m: float, offset: Vector3, surface: String = "gunmetal",
		tint: Color = Color(0.2, 0.2, 0.21)) -> bool:
	if model == null:
		return false
	var path := DIR + id + ".glb"
	if not ResourceLoader.exists(path):
		return false
	var scene := load(path) as PackedScene
	if scene == null:
		return false
	var inst := scene.instantiate() as Node3D
	if inst == null:
		return false
	for child in model.get_children():
		if child is CollisionObject3D or child is CollisionShape3D:
			continue
		if child is Node3D:
			(child as Node3D).visible = false
	inst.name = "Hunyuan_" + id
	inst.scale = Vector3.ONE * scale_m
	inst.position = offset
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.6
	mat.metallic = 0.5 if surface == "gunmetal" else 0.2
	mat.uv1_triplanar = true
	_apply(inst, mat, surface)
	model.add_child(inst)
	print("HUNYUAN_HERO ", id, " scale=", scale_m)
	return true


static func _apply(node: Node, mat: Material, surface: String) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		_fix_normals(mi)
		mi.material_override = mat
		mi.set_meta("surface", surface)
		mi.set_meta("no_material_pass", true)
	for child in node.get_children():
		_apply(child, mat, surface)


## Raw Hunyuan shape.glb files ship without normals, which renders them black. Build smooth normals once at load.
static func _fix_normals(mi: MeshInstance3D) -> void:
	var m := mi.mesh
	if m == null or m.get_surface_count() == 0:
		return
	if m.surface_get_format(0) & Mesh.ARRAY_FORMAT_NORMAL:
		return
	var st := SurfaceTool.new()
	st.create_from(m, 0)
	st.generate_normals()
	mi.mesh = st.commit()
