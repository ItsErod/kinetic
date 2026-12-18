extends Node3D

## Duster effect for the hub area.
@export var dust_color: Color = Color(0.5, 0.5, 0.5)
## Controls the intensity of the dust effect, affecting the number of particles.
@export var dust_intensity: float = 1.0

## Initializes the duster effect when the node is ready.
func _ready() -> void:
	# Checks if the node has the method `get_tree` to ensure it's part of a scene.
	if not has_method("get_tree"):
		return
	
	# Retrieves all nodes in the "dust" group from the current scene tree.
	var dust_nodes = get_tree().get_nodes_in_group("dust")
	for node in dust_nodes:
		# Filters the retrieved nodes to only include GPUParticles3D instances.
		if node is GPUParticles3D:
			_setup_duster(node)

## Sets up a single duster node with specific particle properties.
func _setup_duster(duster: GPUParticles3D) -> void:
	# Creates a new ParticleProcessMaterial for configuring particle properties.
	var material := ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	material.emission_sphere_radius = 1.0
	material.scenario = get_world_3d().scenario
	duster.material_override = material
	
	duster.amount = int(100 * dust_intensity)
	duster.lifetime_randomness = 0.5
	duster.speed_scale = 2.0
	duster.gravity = Vector3.DOWN * 9.81
	
	# Attempts to get the child node named "EmissionSpace".
	var emission_space := duster.get_node_or_null("EmissionSpace")
	# Checks if the "EmissionSpace" node exists and has the method `set_material_override`.
	if emission_space != null and emission_space.has_method("set_material_override"):
		emission_space.set_material_override(material)
	
	duster.color_initial = dust_color
	duster.color_final = dust_color.darkened(0.5)
