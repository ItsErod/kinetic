extends Node3D

## Reusable panel light that matches the KINETIC visual style.
## Builds a thin emissive box and a light source below it.

@export var color: Color = Color(1.0, 0.96, 0.87) # Warm white
@export var energy: float = 6.0 # Default energy level
@export var size: Vector2 = Vector2(1.2, 0.3) # Default size
@export var flicker: bool = false # Flicker effect enabled or not
@export var flicker_seed: int = 42 # Seed for random number generator

@onready var rng := RandomNumberGenerator.new()
@onready var mesh_instance := MeshInstance3D.new()
@onready var light_source := OmniLight3D.new()

func _ready() -> void:
	add_to_group("panel_light")
	rng.seed = flicker_seed
	
	# Create the emissive box
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(size.x, 0.04, size.y)
	
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission_energy_multiplier = 8.0
	material.emission = color
	
	mesh_instance.mesh = box_mesh
	mesh_instance.material_override = material
	add_child(mesh_instance)
	
	# Position the light source below the box
	light_source.light_color = color
	light_source.light_energy = energy
	light_source.omni_range = 8.0
	light_source.shadow_enabled = false
	light_source.transform.origin = Vector3.ZERO - Vector3.UP * 0.06
	add_child(light_source)
	
	if flicker:
		set_process(true)

func _process(delta: float) -> void:
	if not flicker:
		return
	
	if rng.randf() < delta / (3.0 + rng.randf() * 9.0):
		light_source.light_energy = energy * 0.2
	else:
		light_source.light_energy = energy

func set_energy(f: float) -> void:
	energy = f
	light_source.light_energy = energy

func set_color(c: Color) -> void:
	color = c
	var mat := mesh_instance.material_override as StandardMaterial3D
	if mat:
		mat.albedo_color = color
		mat.emission = color
	light_source.light_color = color

static func create(p_color: Color, p_energy: float, p_size: Vector2) -> Node3D:
	var node: Node3D = load("res://scripts/visual/panel_light.gd").new()
	node.color = p_color
	node.energy = p_energy
	node.size = p_size
	return node
