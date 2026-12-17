extends Node3D

@export var size: Vector3 = Vector3(1, 2, 0.5)
@export var humidity: float = 0.7

@onready var mesh_instance: MeshInstance3D = MeshInstance3D.new()
@onready var particles: CPUParticles3D = CPUParticles3D.new()

func _ready() -> void:
	# Create and configure the mesh
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh_instance.mesh = box_mesh
	
	# Create and configure the material
	var metal_material := StandardMaterial3D.new()
	metal_material.metallic = 0.8
	metal_material.specular = 0.5
	mesh_instance.material_override = metal_material
	
	# Add the mesh to the scene
	add_child(mesh_instance)
	
	# Create and configure the particles
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 0.5
	particles.lifetime = 2.0
	particles.speed_scale = 1.0
	particles.gravity = Vector3(0, -9.8, 0)
	
	# Add the particles to the scene
	add_child(particles)
