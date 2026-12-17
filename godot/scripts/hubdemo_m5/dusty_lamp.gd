extends Node3D

## Autoload this script as DustyLamp in the project settings.

@export var lamp_size: Vector3 = Vector3(1, 2, 0.5)
@export var dust_emission_rate: int = 10

@onready var cylinder_mesh_instance: MeshInstance3D = MeshInstance3D.new()
@onready var dust_particles: CPUParticles3D = CPUParticles3D.new()

func _ready() -> void:
	# Create and configure the cylinder mesh
	var cylinder_mesh := CylinderMesh.new()
	cylinder_mesh.radius_top = lamp_size.x / 2
	cylinder_mesh.radius_bottom = lamp_size.x / 2
	cylinder_mesh.height = lamp_size.y
	cylinder_mesh.regenerate_normals()
	
	cylinder_mesh_instance.mesh = cylinder_mesh
	add_child(cylinder_mesh_instance)
	
	# Create and configure the dust particles
	dust_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	dust_particles.emission_sphere_radius = lamp_size.x / 2
	dust_particles.lifetime = 1.0
	dust_particles.speed = 0.5
	dust_particles.gravity = Vector3(0, -1, 0)
	dust_particles.emission_rate = dust_emission_rate
	dust_particles.color_ramp.interpolate = true
	
	var color_ramp := Gradient.new()
	color_ramp.colors.append(Color(0.8, 0.8, 0.8, 1))
	color_ramp.colors.append(Color(0.5, 0.5, 0.5, 0))
	dust_particles.color_ramp = color_ramp
	
	add_child(dust_particles)
	
	# Add a flickering light effect
	var flicker_shader := Shader.new()
	flicker_shader.code = """
shader_type spatial;
render_mode blend_add, unshaded;

uniform sampler2D texture_albedo : hint_albedo;
uniform float flicker_intensity = 0.1;

void fragment() {
	vec4 albedo_tex = texture(texture_albedo, FRAGCOORD.xy / SCREEN_PIXEL_SIZE);
	ALBEDO = albedo_tex.rgb;
	EMISSION += albedo_tex.rgb * flicker_intensity * sin(TIME);
}
"""
	
	var material := StandardMaterial3D.new()
	material.shader = flicker_shader
	cylinder_mesh_instance.material_override = material
