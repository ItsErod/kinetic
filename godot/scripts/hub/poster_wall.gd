extends Node3D
## Child of a wall node in the hub. Fills a wall area with a grid of poster quads.

@export var corp: String = "kestrel"
@export var cols: int = 4
@export var rows: int = 3
@export var seed: int = 1337

const KESTREL := Color(0.85, 0.2, 0.15)
const BASTION := Color(0.2, 0.45, 0.9)
const NFR := Color(0.2, 0.8, 0.6)

const SLOGANS := {
	"kestrel": ["PROTECT THE FUTURE", "TRUST THE MACHINE", "ORDER IS FREEDOM", "THE FUTURE IS NOW"],
	"bastion": ["HOLD THE LINE", "STRENGTH IS SILENCE", "NO ONE IS LEFT BEHIND", "THE WALL REMEMBERS"],
	"nfr": ["SIGNAL IS NOISE", "LISTEN DEEPER", "THE NETWORK SEES", "STATIC IS TRUTH"],
}

const ATLAS_PATHS := {
	"kestrel": "res://assets/local/textures/decals/kestrel_posters",
	"bastion": "res://assets/local/textures/decals/bastion_posters",
	"nfr": "res://assets/local/textures/decals/nfr_posters",
}

var _rng: RandomNumberGenerator
var _rects: Array = []
var _atlas_tex: Texture2D
var _corp_color: Color
var _slogans: Array = []


func _ready() -> void:
	_rng = RandomNumberGenerator.new()
	_rng.seed = seed
	_corp_color = _color_for(corp)
	_slogans = SLOGANS.get(corp, ["POSTER"])
	_load_atlas()
	_build_grid()


func _color_for(c: String) -> Color:
	match c:
		"kestrel":
			return KESTREL
		"bastion":
			return BASTION
		"nfr":
			return NFR
		_:
			return Color(0.5, 0.5, 0.5)


func _load_atlas() -> void:
	var base: String = ATLAS_PATHS.get(corp, "")
	if base == "":
		return
	var tex_path: String = base + ".png"
	var json_path: String = base + ".json"
	if not ResourceLoader.exists(tex_path):
		return
	var tex: Texture2D = load(tex_path)
	if tex == null:
		return
	_atlas_tex = tex
	if ResourceLoader.exists(json_path):
		var file: FileAccess = FileAccess.open(json_path, FileAccess.READ)
		if file != null:
			var text: String = file.get_as_text()
			file.close()
			var parsed: Variant = JSON.parse_string(text)
			if parsed is Dictionary and parsed.has("rects"):
				var raw: Array = parsed["rects"]
				for r in raw:
					if r is Dictionary and r.has("x") and r.has("y") and r.has("w") and r.has("h"):
						_rects.append(Vector4(r["x"], r["y"], r["w"], r["h"]))


func _build_grid() -> void:
	var cell_w: float = 1.2
	var cell_h: float = 1.6
	var gap: float = 0.15
	var total_w: float = cols * cell_w + (cols - 1) * gap
	var total_h: float = rows * cell_h + (rows - 1) * gap
	for r in rows:
		for c in cols:
			var x: float = -total_w / 2.0 + c * (cell_w + gap) + cell_w / 2.0
			var y: float = total_h / 2.0 - r * (cell_h + gap) - cell_h / 2.0
			_make_poster(x, y, cell_w, cell_h)


func _make_poster(x: float, y: float, w: float, h: float) -> void:
	var quad := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(w, h)
	quad.mesh = mesh
	quad.position = Vector3(x, y, 0.0)
	quad.rotation.y = _rng.randf_range(-0.052, 0.052)
	quad.rotation.z = _rng.randf_range(-0.052, 0.052)
	quad.position.x += _rng.randf_range(-0.04, 0.04)
	quad.position.y += _rng.randf_range(-0.04, 0.04)
	_apply_material(quad, mesh)
	add_child(quad)
	_add_label(quad, w, h)


func _apply_material(quad: MeshInstance3D, mesh: QuadMesh) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if _atlas_tex != null and _rects.size() > 0:
		var idx: int = _rng.randi_range(0, _rects.size() - 1)
		var rect: Vector4 = _rects[idx]
		mat.albedo_texture = _atlas_tex
		mat.uv1_transform = _uv_transform(rect, mesh.size)
	else:
		mat.albedo_color = _corp_color
	mesh.material = mat


func _uv_transform(rect: Vector4, size: Vector2) -> Transform2D:
	var t := Transform2D()
	t.x = Vector2(rect.x, 0.0)
	t.y = Vector2(0.0, rect.y)
	t.origin = Vector2(rect.z, rect.w)
	return t


func _add_label(quad: MeshInstance3D, w: float, h: float) -> void:
	var label := Label3D.new()
	label.text = _slogans[_rng.randi_range(0, _slogans.size() - 1)]
	label.position = Vector3(0.0, 0.0, 0.01)
	label.scale = Vector3(0.001, 0.001, 0.001)
	label.size = Vector2(w * 0.8, h * 0.15)
	label.font_size = 16
	label.pixel_size = 0.001
	label.modulate = Color(1.0, 1.0, 1.0, 0.9)
	label.billboard = 0
	quad.add_child(label)
