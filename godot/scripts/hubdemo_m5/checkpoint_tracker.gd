extends Node3D

@export var radius: float = 1.0
@export var checkpoint_id: int = 0

@onready var sphere_mesh := SphereMesh.new()
@onready var emissive_material := StandardMaterial3D.new()
@onready var particles := CPUParticles3D.new()

func _ready() -> void:
	# Set up the sphere mesh
	sphere_mesh.radius = radius
	
	# Configure the emissive material
	emissive_material.albedo_color = Color(0.25, 1.0, 0.25) # Green emissive
	emissive_material.features |= StandardMaterial3D.FEATURE_EMISSION
	
	# Create a MeshInstance3D and assign the sphere mesh and material
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = sphere_mesh
	mesh_instance.material_override = emissive_material
	add_child(mesh_instance)
	
	# Set up the particles for checkpoint effect
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = radius
	particles.lifetime = 1.0
	particles.speed = 2.0
	particles.color_ramp.interpolate = true
	
	var color_ramp := Gradient.new()
	color_ramp.colors.append(Color(0.25, 1.0, 0.25)) # Green
	color_ramp.colors.append(Color(0.1, 0.5, 0.1)) # Darker green
	particles.color_ramp = color_ramp
	
	add_child(particles)
	
	# Trigger the particles effect
	particles.one_shot = true
	particles.emit()
