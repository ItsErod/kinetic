## Child of a Node3D in the hub scene; use StencilDecal.make() to spawn one.
class_name StencilDecal
extends Node3D

@export var text_key: String = "RECRUIT ASSEMBLY BAY"
@export var size_m: Vector2 = Vector2(2.0, 0.5)

const ATLAS_TEX := "res://assets/local/textures/decals/stencil_atlas.png"
const ATLAS_JSON := "res://assets/local/textures/decals/stencil_atlas.json"
const EXCLUDE_LAYERS := 0x00080000 | 0x00100000

static func make(text_key: String, size_m: Vector2, pos: Vector3, rot: Vector3) -> Node3D:
	var d: Node3D = (load("res://scripts/hub/stencil_decal.gd") as GDScript).new()
	d.text_key = text_key
	d.size_m = size_m
	d.position = pos
	d.rotation = rot
	return d

func _ready() -> void:
	_build()

func _build() -> void:
	var atlas_ok := ResourceLoader.exists(ATLAS_TEX)
	if atlas_ok:
		atlas_ok = _atlas_json_ok()
	if atlas_ok:
		_build_decal()
	else:
		_build_label()

func _atlas_json_ok() -> bool:
	if not ResourceLoader.exists(ATLAS_JSON):
		return false
	var f := FileAccess.open(ATLAS_JSON, FileAccess.READ)
	if f == null:
		return false
	var txt := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if parsed == null:
		return false
	if not (parsed is Dictionary):
		return false
	return true

func _build_decal() -> void:
	var decal := Decal.new()
	decal.name = "Decal"
	decal.size = Vector3(size_m.x, size_m.y, 0.05)
	decal.modulate = Color(0.9, 0.9, 0.9, 1.0)
	decal.light_energy = 0.0
	decal.shadow_energy = 0.0
	decal.transmission_energy = 0.0
	decal.albedo_texture = load(ATLAS_TEX)
	decal.albedo_mode = 0
	decal.albedo_mix = 1.0
	decal.normal_texture = null
	decal.normal_mix = 0.0
	decal.roughness_texture = null
	decal.roughness_mix = 0.0
	decal.metallic_texture = null
	decal.metallic_mix = 0.0
	decal.emission_texture = null
	decal.emission_energy = 0.0
	decal.ao_texture = null
	decal.ao_mix = 0.0
	decal.distance_fade_min_distance = 0.0
	decal.distance_fade_max_distance = 100.0
	decal.exclude_layers = EXCLUDE_LAYERS
	add_child(decal)

func _build_label() -> void:
	var label := Label3D.new()
	label.name = "Label"
	label.text = text_key
	label.font_size = int(size_m.y * 100.0)
	label.modulate = Color(0.9, 0.9, 0.9, 1.0)
	label.outline_size = 4
	label.outline_modulate = Color(0.0, 0.0, 0.0, 0.6)
	label.pixel_size = 0.001
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	add_child(label)
