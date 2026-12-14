extends Node3D

## Puddle decals for KINETIC game.

@export var puddle_count := 18
@export var puddle_size_min := 1.5
@export var puddle_size_max := 4.0
@export var puddle_height := 0.5
@export var puddle_seed := 3
@export var puddle_distance_min := 5.0
@export var puddle_cull_mask := 0x7FFFFE # Layers 19 and 20 excluded

const ORM_PATH := "res://textures/puddle_orm.png"

var noise_texture := NoiseTexture2D.new()


func _ready() -> void:
	add_to_group("puddles")
	var noise := FastNoiseLite.new()
	noise.seed = puddle_seed
	noise.frequency = 0.1
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 6
	noise.fractal_gain = 0.5
	noise.fractal_lacunarity = 2.0
	noise_texture.noise = noise
	var orm_texture: Texture2D = null
	if ResourceLoader.exists(ORM_PATH):
		orm_texture = load(ORM_PATH)

	var rng := RandomNumberGenerator.new()
	rng.seed = puddle_seed
	for i in range(puddle_count):
		var puddle := Decal.new()
		puddle.texture_albedo = noise_texture
		if orm_texture:
			puddle.texture_orm = orm_texture
		puddle.size = Vector3(rng.randf_range(puddle_size_min, puddle_size_max), puddle_height, rng.randf_range(puddle_size_min, puddle_size_max))

		var pos := Vector3()
		while true:
			pos.x = rng.randf() * 100.0 - 50.0
			pos.z = rng.randf() * 100.0 - 50.0
			if pos.distance_to(Vector3.ZERO) >= puddle_distance_min:
				break
		pos.y = puddle_height / 2.0

		puddle.cull_mask = puddle_cull_mask
		add_child(puddle)
		puddle.position = pos


func set_wetness(f: float) -> void:
	for child in get_children():
		if child is Decal:
			child.albedo_mix = f
