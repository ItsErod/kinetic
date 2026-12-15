extends Node3D

## Duster effect for the hub area.
@export var dust_color: Color = Color(0.5, 0.5, 0.5)
## Controls the intensity of the dust effect, affecting the number of particles.
@export var dust_intensity: float = 1.0

## Initializes the duster effect when the node is ready.
func _ready() -> void:
	if not has_method("get_tree"):
		return
	
	var dust_nodes = get_tree().get_nodes_in_group("dust")
	for node in dust_nodes:
		if node is GPUParticles3D:
			_setup_duster(node)

## Sets up a single duster node with specific particle properties.
func _setup_duster(duster: GPUParticles3D) -> void:
	var material := ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	material.emission_sphere_radius = 1.0
	material.scenario = get_world_3d().scenario
	duster.material_override = material
	
	duster.amount = int(100 * dust_intensity)
	duster.lifetime_randomness = 0.5
	duster.speed_scale = 2.0
	duster.gravity = Vector3.DOWN * 9.81
	
	var emission_space := duster.get_node_or_null("EmissionSpace")
	if emission_space != null and emission_space.has_method("set_material_override"):
		emission_space.set_material_override(material)
	
	duster.color_initial = dust_color
	duster.color_final = dust_color.darkened(0.5)
