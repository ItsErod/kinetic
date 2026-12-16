## A Godot script for a spatial object that applies a screen-space distortion effect using a custom shader.
extends MeshInstance3D

## Holds the strength of the distortion effect.
@export var strength: float = 0.01
## Controls the speed of the distortion effect.
@export var speed: float = 0.3

## Stores the material used by the mesh instance.
@onready var shader_material: ShaderMaterial = ShaderMaterial.new()
## Contains the shader code applied to the material.
@onready var shader: Shader = Shader.new()

## Initializes the mesh and sets up the shader when the node is ready.
func _ready() -> void:
	# Create a simple quad mesh
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(100.0, 100.0)
	mesh.mesh_data.flip_faces = true
	self.mesh = mesh
	
	# Set up the shader
	shader.code = """
shader_type spatial;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture;
uniform float strength = 0.01;
uniform float speed = 0.3;

void fragment() {
	vec2 uv = FRAGCOORD.xy / SCREEN_PIXEL_SIZE;
	vec2 noise_uv = uv * vec2(0.5, 0.5) + vec2(sin(TIME * speed), cos(TIME * speed)) * strength;
	float noise = texture(screen_texture, noise_uv).r;
	
	uv += (noise - 0.5) * strength;
	ALBEDO = texture(screen_texture, uv).rgb;
}
"""
	
	shader_material.shader = shader
	self.material_override = shader_material
	
	# Billboard off
	self.rotation_degrees.x = 90.0

## Called every frame, updates shader uniforms if the method exists.
func _process(delta: float) -> void:
	if has_method("_update_shader_uniforms"):
		_update_shader_uniforms()
	
## Updates the shader parameters with the current values of `strength` and `speed`.
func _update_shader_uniforms() -> void:
	if shader_material.has_shader_parameter("strength"):
		shader_material.set_shader_parameter("strength", strength)
	if shader_material.has_shader_parameter("speed"):
		shader_material.set_shader_parameter("speed", speed)
