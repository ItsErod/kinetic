extends Node3D
## Wallrun Arc Visual Effect
## Shows the arc path during a wallrun using particles.

@export var arc_color := Color(1.0, 0.25, 0.2) # Red accent
@export var arc_width := 0.1
@export var arc_duration := 0.5

@onready var particle_system := ParticleSystem3D.new()
@onready var material := ShaderMaterial.new()

func _ready() -> void:
	group = "visual_effects"
	
	# Create and configure the particle system
	particle_system.emitting = false
	particle_system.lifetime_randomness = 0.0
	particle_system.amount = 10
	particle_system.process_material = material
	
	# Set up the shader material
	material.shader_code = """
shader_type particles;
uniform vec4 color : hint_color = vec4(1.0, 0.25, 0.2, 1.0);
void fragment() {
	COLOR = color;
}
"""
	
	add_child(particle_system)

func show_arc(start_pos: Vector3, end_pos: Vector3) -> void:
	# Calculate direction and length of the arc
	var direction := (end_pos - start_pos).normalized()
	var length := (end_pos - start_pos).length()
	
	# Configure particle system for the arc
	particle_system.transform.origin = start_pos
	particle_system.emission_shape = PARTICLE_SYSTEM_EMISSION_SHAPE_POINT
	particle_system.emission_sphere_radius = 0.0
	particle_system.linear_velocity = direction * length / arc_duration
	particle_system.radial_velocity = 0.0
	particle_system.tangential_velocity = 0.0
	particle_system.gravity = Vector3.ZERO
	particle_system.damping = 0.0
	particle_system.spread = 0.0
	particle_system.color_initial = arc_color
	particle_system.color_final = arc_color
	particle_system.scale_initial = arc_width
	particle_system.scale_final = arc_width
	
	# Start emitting particles
	particle_system.emitting = true
	await get_tree().create_timer(arc_duration).timeout
	particle_system.emitting = false
