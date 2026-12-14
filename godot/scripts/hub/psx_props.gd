extends Node3D
# Dresses the graybox hub with third-party PSX meshes.
# The meshes are local only (git-ignored), so every placement is skipped
# quietly when its file is missing.

const BASE := "res://assets/thirdparty/isberg-psx-military-base/extracted/PSX_Military_Base_Pack/props/mrf_anomaly/"
const INDUSTRIAL := "res://assets/thirdparty/godgoldfear-psx-industrial/Industrial_exterior_v2.glb"
const BARREL := BASE + "mrf_an_burning_barrel.glb"
const TANK := BASE + "mrf_an_burst_tank.glb"
const PIPE := BASE + "mrf_an_drip_pipe.glb"
const WALL := BASE + "mrf_an_vines_wall.glb"

# Each entry: [path, position, yaw_deg, scale]
var placements: Array = [
	# Barrels flanking the range firing line (outside the range lane)
	[BARREL, Vector3(-13.0, 0.0, 29.0), 0.0, 1.0],
	[BARREL, Vector3(-13.5, 0.0, 31.0), 35.0, 1.0],
	[BARREL, Vector3(13.0, 0.0, 29.0), 0.0, 1.0],
	[BARREL, Vector3(13.5, 0.0, 31.0), -35.0, 1.0],
	# Perimeter walls and pipes
	[WALL, Vector3(-58.0, 0.0, -30.0), 90.0, 1.0],
	[WALL, Vector3(58.0, 0.0, -30.0), -90.0, 1.0],
	[WALL, Vector3(-30.0, 0.0, -58.0), 0.0, 1.0],
	[WALL, Vector3(30.0, 0.0, -58.0), 0.0, 1.0],
	[PIPE, Vector3(-58.0, 0.0, 20.0), 90.0, 1.0],
	[PIPE, Vector3(58.0, 0.0, 20.0), -90.0, 1.0],
	# Red zone (west) base props
	[TANK, Vector3(-24.0, 0.0, -20.0), 15.0, 1.0],
	[TANK, Vector3(-26.0, 0.0, 0.0), -20.0, 1.0],
	[BARREL, Vector3(-22.0, 0.0, 10.0), 0.0, 1.0],
	# Blue zone (east) base props
	[TANK, Vector3(24.0, 0.0, -20.0), -15.0, 1.0],
	[TANK, Vector3(26.0, 0.0, 0.0), 20.0, 1.0],
	[BARREL, Vector3(22.0, 0.0, 10.0), 0.0, 1.0],
	# Industrial backdrop beyond the north perimeter
	[INDUSTRIAL, Vector3(0.0, 0.0, -70.0), 180.0, 1.0],
]


func _ready() -> void:
	for p in placements:
		_place(p[0], p[1], p[2], p[3])


func _place(path: String, pos: Vector3, yaw_deg: float = 0.0, scale_f: float = 1.0) -> void:
	if not ResourceLoader.exists(path):
		return
	if not _import_ready(path):
		return
	var res = load(path)
	if not (res is PackedScene):
		return
	var inst = (res as PackedScene).instantiate()
	if not (inst is Node3D):
		if inst != null:
			inst.queue_free()
		return
	var node: Node3D = inst
	node.position = pos
	node.rotation_degrees.y = yaw_deg
	node.scale = Vector3.ONE * scale_f
	add_child(node)
	_apply_nearest(node)


# A .import stub can exist without its imported cache (fresh checkout),
# which makes load() print errors. Check the cached file first.
func _import_ready(path: String) -> bool:
	var import_path := path + ".import"
	if not FileAccess.file_exists(import_path):
		return true
	var cfg := ConfigFile.new()
	if cfg.load(import_path) != OK:
		return false
	var dest = cfg.get_value("remap", "path", "")
	if typeof(dest) != TYPE_STRING or dest == "":
		return false
	return FileAccess.file_exists(dest)


func _apply_nearest(root: Node) -> void:
	for child in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = child
		if mi.mesh == null:
			continue
		for i in range(mi.mesh.get_surface_count()):
			var mat = mi.get_active_material(i)
			if mat is BaseMaterial3D:
				var dup: BaseMaterial3D = mat.duplicate()
				dup.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				mi.set_surface_override_material(i, dup)
