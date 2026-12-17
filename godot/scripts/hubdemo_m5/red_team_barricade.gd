extends Node3D

@export var size: Vector3 = Vector3(2, 1, 0.5)
@export var health: int = 100

@onready var mesh_instance: MeshInstance3D = MeshInstance3D.new()
@onready var debris_particles: CPUParticles3D = CPUParticles3D.new()

func _ready():
	# Create the barricade mesh
	var box_mesh = BoxMesh.new()
	box_mesh.size = size
	
	# Create the material
	var metal_material = StandardMaterial3D.new()
	metal_material.albedo_color = Color(0.8, 0.8, 0.8)
	metal_material.metallic = 1.0
	metal_material.specular = 0.5
	
	# Assign the mesh and material to the MeshInstance3D
	mesh_instance.mesh = box_mesh
	mesh_instance.material_override = metal_material
	
	# Add the mesh instance to this node
	add_child(mesh_instance)
	
	# Configure debris particles
	debris_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	debris_particles.box_extents = size / 2
	debris_particles.lifetime = 1.0
	debris_particles.speed_min = 5.0
	debris_particles.speed_max = 10.0
	debris_particles.gravity = Vector3(0, -9.8, 0)
	
	# Add the debris particles to this node
	add_child(debris_particles)

func take_damage(amount: int) -> void:
	health -= amount
	if health <= 0:
		emit_signal("destroyed")
		queue_free()

signal destroyed()
