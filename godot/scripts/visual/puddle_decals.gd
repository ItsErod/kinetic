extends Node3D

## Puddle decals for KINETIC game.

@export var puddle_count = 18
@export var puddle_size_min = 1.5
@export var puddle_size_max = 4.0
@export var puddle_height = 0.5
@export var puddle_seed = 3
@export var puddle_distance_min = 5.0
@export var puddle_cull_mask = 0x7FFFFE # Layers 19 and 20 excluded

@onready var noise_texture = NoiseTexture2D.new()
@onready var orm_texture = preload("res://textures/puddle_orm.png")

func _ready() -> void:
	group_name = "puddles"
	noise_texture.noise.base_rid = FastNoiseLite.new().rid
	noise_texture.noise.seed = puddle_seed
	noise_texture.noise.frequency = 0.1
	noise_texture.noise.octaves = 6
	noise_texture.noise.persistence = 0.5
	noise_texture.noise.lacunarity = 2.0
	noise_texture.noise.fractal_type = FastNoiseLite.FRACTAL_TYPE_FBM
	noise_texture.noise.interp = FastNoiseLite.INTERP_LINEAR
	
	for i in range(puddle_count):
		var puddle = Decal.new()
		puddle.texture_albedo = noise_texture
		puddle.texture_orm = orm_texture
		puddle.size = Vector3(rand_range(puddle_size_min, puddle_size_max), puddle_height, rand_range(puddle_size_min, puddle_size_max))
		
		var pos = Vector3()
		do {
			pos.x = randf() * 100 - 50
			pos.z = randf() * 100 - 50
		} while (pos.distance_to(Vector3.ZERO) < puddle_distance_min)
		
		pos.y = get_world_3d().direct_space_state.map_get_closest_point(pos).y + puddle_height / 2
		puddle.global_transform.origin = pos
		
		puddle.cull_mask = puddle_cull_mask
		add_child(puddle)

func set_wetness(f: float) -> void:
	for child in get_children():
		if child is Decal:
			child.material_override.albedo_mix = f
