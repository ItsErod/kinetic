## Child of the arena root (or autoload). Builds the red/blue/white area light rig in code.
extends Node3D

const RED := Color(1.0, 0.18, 0.12)
const BLUE := Color(0.12, 0.36, 1.0)
const WARM := Color(1.0, 0.9, 0.75)
const COOL := Color(0.85, 0.9, 1.0)

var _spots: Array[SpotLight3D] = []
var _omnis: Array[OmniLight3D] = []
var _fills: Array[SpotLight3D] = []
var _base: Dictionary = {}
var _flicker_t: float = 0.0
var _flicker_active: bool = false
var _flicker_zone: String = ""
var _flicker_dur: float = 0.0
var _intensity: float = 1.0
var _shadow_budget: int = 2

func _ready() -> void:
	add_to_group("area_lights")
	_build()
	_apply()
	var rig := get_tree().get_first_node_in_group("team_light_rig")
	if rig != null:
		print("area_lights: found existing 'team_light_rig' node; integrator should remove it.")

func _process(delta: float) -> void:
	if not _flicker_active:
		return
	_flicker_t += delta
	if _flicker_t >= _flicker_dur:
		_flicker_active = false
		_apply()
		return
	var n := _flicker_t / _flicker_dur
	var v: float = 1.0
	if n < 0.15:
		v = 0.2 + 0.8 * (n / 0.15)
	elif n < 0.3:
		v = 0.3 + 0.7 * randf()
	elif n < 0.5:
		v = 0.5 + 0.5 * randf()
	else:
		v = 0.8 + 0.2 * (1.0 - (n - 0.5) / 0.5)
	_apply_zone(_flicker_zone, v)

func set_shadow_budget(n: int) -> void:
	_shadow_budget = maxi(0, n)
	_apply()

func set_intensity(f: float) -> void:
	_intensity = f
	_apply()

func flicker(zone: String, seconds: float) -> void:
	_flicker_zone = zone
	_flicker_dur = maxf(0.2, seconds)
	_flicker_t = 0.0
	_flicker_active = true

func _build() -> void:
	_place_zone("red", -30.0, RED, 12.0)
	_place_zone("blue", 30.0, BLUE, 12.0)
	_place_zone("center", 0.0, WARM, 9.0)
	_place_rims()
	_place_fills()

func _place_zone(zone: String, cx: float, col: Color, energy: float) -> void:
	var xs := [-24.0, -12.0, 0.0, 12.0, 24.0, 36.0]
	for i in range(xs.size()):
		var x: float = cx + xs[i]
		var y: float = 7.2
		var z: float = 0.0
		var spot := SpotLight3D.new()
		spot.position = Vector3(x, y, z)
		spot.light_color = col
		spot.light_energy = energy
		spot.light_range = 18.0
		spot.spot_angle = 55.0
		spot.attenuation = 1.0
		spot.shadow_enabled = false
		spot.shadow_softness = 1.0
		spot.rotation = Vector3(deg_to_rad(12.0), 0.0, 0.0)
		add_child(spot)
		_spots.append(spot)
		_base[spot] = {"zone": zone, "energy": energy, "shadow": i < 2}
		_add_housing(spot, col)

func _place_rims() -> void:
	for side in [-1.0, 1.0]:
		var col := RED if side < 0.0 else BLUE
		for x in range(-48, 49, 12):
			var omni := OmniLight3D.new()
			omni.position = Vector3(float(x), 1.0, side * 24.0)
			omni.light_color = col
			omni.light_energy = 1.5
			omni.light_range = 7.0
			add_child(omni)
			_omnis.append(omni)
			_base[omni] = {"zone": "red" if side < 0.0 else "blue", "energy": 1.5, "shadow": false}
			_add_housing(omni, col)

func _place_fills() -> void:
	for x in [-6.0, 6.0]:
		var spot := SpotLight3D.new()
		spot.position = Vector3(x, 7.2, 0.0)
		spot.light_color = COOL
		spot.light_energy = 6.0
		spot.light_range = 14.0
		spot.spot_angle = 70.0
		spot.attenuation = 1.0
		spot.shadow_enabled = false
		spot.rotation = Vector3(deg_to_rad(10.0), 0.0, 0.0)
		add_child(spot)
		_fills.append(spot)
		_base[spot] = {"zone": "center", "energy": 6.0, "shadow": false}
		_add_housing(spot, COOL)

func _add_housing(light: Light3D, col: Color) -> void:
	var box := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.6, 0.25, 0.6)
	box.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.08, 0.08, 0.1)
	mat.roughness = 0.6
	mat.metallic = 0.3
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.0
	box.material_override = mat
	box.position = light.position + Vector3(0.0, 0.18, 0.0)
	add_child(box)

func _apply() -> void:
	for s in _spots:
		var b: Dictionary = _base[s]
		var e: float = b["energy"] * _intensity
		s.light_energy = e
		s.shadow_enabled = bool(b["shadow"]) and _shadow_budget > 0
		_shadow_budget -= 1 if s.shadow_enabled else 0
	for o in _omnis:
		var b: Dictionary = _base[o]
		o.light_energy = b["energy"] * _intensity
	for f in _fills:
		var b: Dictionary = _base[f]
		f.light_energy = b["energy"] * _intensity

func _apply_zone(zone: String, v: float) -> void:
	for s in _spots:
		var b: Dictionary = _base[s]
		if b["zone"] == zone:
			s.light_energy = b["energy"] * _intensity * v
	for o in _omnis:
		var b: Dictionary = _base[o]
		if b["zone"] == zone:
			o.light_energy = b["energy"] * _intensity * v
