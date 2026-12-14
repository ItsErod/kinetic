extends Node3D
## Child of the hub scene root. Builds 120 procedural grime decals.

var _decals: Array = []
var _density: float = 1.0

func _ready() -> void:
	add_to_group("grime_decals")
	_build()

func _build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var floor_tex := _tex(Color(0.15, 0.14, 0.13))
	var wall_tex := _tex(Color(0.1, 0.1, 0.11))
	var edge_tex := _tex(Color(0.12, 0.11, 0.1))
	var oil_tex := _tex(Color(0.05, 0.05, 0.06))
	var crack_tex := _tex(Color(0.18, 0.17, 0.16))
	var soot_tex := _tex(Color(0.04, 0.04, 0.04))
	var texs := [floor_tex, wall_tex, edge_tex, oil_tex, crack_tex, soot_tex]
	for i in range(120):
		var d := Decal.new()
		d.texture_albedo = texs[i % 6]
		d.albedo_mix = 0.6
		d.upper_fade = 0.2
		d.lower_fade = 0.2
		d.normal_fade = 0.3
		d.distance_fade_begin = 40.0
		d.distance_fade_length = 20.0
		d.cull_mask = ~((1 << 19) | (1 << 20))
		_place(d, i, rng)
		d.visible = _vis(i)
		_decals.append(d)
		add_child(d)

func _place(d: Decal, i: int, rng: RandomNumberGenerator) -> void:
	if i < 60:
		d.position = Vector3(rng.randf_range(-55, 55), 0.5, rng.randf_range(-55, 55))
		d.rotation = Vector3(-PI / 2, 0, rng.randf_range(0, TAU))
		d.size = Vector3.ONE * rng.randf_range(2, 5)
	elif i < 100:
		var side := i % 4
		var x := rng.randf_range(-55, 55)
		var z := rng.randf_range(-55, 55)
		match side:
			0:
				d.position = Vector3(x, 6, 55)
				d.rotation = Vector3(0, PI, 0)
			1:
				d.position = Vector3(x, 6, -55)
				d.rotation = Vector3(0, 0, 0)
			2:
				d.position = Vector3(55, 6, z)
				d.rotation = Vector3(0, -PI / 2, 0)
			_:
				d.position = Vector3(-55, 6, z)
				d.rotation = Vector3(0, PI / 2, 0)
		d.size = Vector3.ONE * 6.0
	else:
		var x := rng.randf_range(-55, 55)
		var z := rng.randf_range(-55, 55)
		d.position = Vector3(x, 3, z)
		d.rotation = Vector3(0, rng.randf_range(0, TAU), 0)
		d.size = Vector3.ONE * 3.0

func _tex(col: Color) -> NoiseTexture2D:
	var t := NoiseTexture2D.new()
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX
	n.frequency = 0.08
	n.fractal_octaves = 4
	t.noise = n
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, col)
	t.color_ramp = g
	t.width = 128
	t.height = 128
	return t

func _vis(i: int) -> bool:
	return i < int(120 * _density)

func set_density(f: float) -> void:
	_density = clampf(f, 0.0, 1.0)
	for i in range(_decals.size()):
		_decals[i].visible = _vis(i)
