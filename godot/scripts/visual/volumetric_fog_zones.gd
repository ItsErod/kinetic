extends Node3D
## Child of the arena root; adds local FogVolume zones for mood. Group "fog_zones".

var _volumes: Array[FogVolume] = []
var _enabled: bool = true
var _density_scale: float = 1.0


func _ready() -> void:
	add_to_group("fog_zones")
	_build_hub_haze()
	_build_west_red()
	_build_east_blue()
	_build_parkour_mist()
	_apply()


func set_density_scale(f: float) -> void:
	_density_scale = maxf(0.0, f)
	_apply()


func set_enabled(on: bool) -> void:
	_enabled = on
	_apply()


func _apply() -> void:
	for v in _volumes:
		if v == null:
			continue
		v.visible = _enabled
		if _enabled:
			(v.material as FogMaterial).density = float(v.get_meta("base_density", 0.0)) * _density_scale
		else:
			(v.material as FogMaterial).density = 0.0


func _make_volume(pos: Vector3, size: Vector3, density: float, albedo: Color, emission: Color) -> FogVolume:
	var v := FogVolume.new()
	v.position = pos
	v.size = size
	var mat := FogMaterial.new()
	mat.density = density
	mat.albedo = albedo
	mat.emission = emission
	v.material = mat
	v.set_meta("base_density", density)
	add_child(v)
	_volumes.append(v)
	return v


func _build_hub_haze() -> void:
	_make_volume(Vector3(0, 3, 0), Vector3(40, 6, 40), 0.02, Color(0.9, 0.7, 0.5), Color.BLACK)


func _build_west_red() -> void:
	_make_volume(Vector3(-35, 4, 0), Vector3(30, 8, 60), 0.015, Color(1.0, 0.45, 0.40), Color.BLACK)


func _build_east_blue() -> void:
	_make_volume(Vector3(35, 4, 0), Vector3(30, 8, 60), 0.015, Color(0.40, 0.55, 1.0), Color.BLACK)


func _build_parkour_mist() -> void:
	_make_volume(Vector3(0, 0.6, 0), Vector3(80, 1.2, 8), 0.01, Color(0.8, 0.8, 0.85), Color.BLACK)
