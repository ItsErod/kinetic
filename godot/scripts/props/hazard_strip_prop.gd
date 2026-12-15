## Creates and configures a simple rectangular prism mesh with animated transparency for use as a hazard strip.
extends Node3D

## Holds the MeshInstance3D node that will display the hazard strip.
@onready var mesh_instance := MeshInstance3D.new()
## Stores the ShaderMaterial used to animate the transparency of the hazard strip.
@onready var material := ShaderMaterial.new()

## Initializes the hazard strip by creating its mesh, setting up its shader, and adding it to the scene.
func _ready() -> void:
	# Create a simple rectangular prism mesh for the hazard strip
	var size = Vector3(2.0, 0.1, 10.0)
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	
	# Assign the mesh to the MeshInstance3D
	mesh_instance.mesh = box_mesh
	
	# Set up the shader material
	material.shader_code = """
shader_type spatial;
render_mode unshaded;

uniform vec4 base_color : hint_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform float time_speed : hint_range(0.0, 1.0) = 0.5;

void fragment() {
	vec2 uv = FRAGCOORD.xy / SCREEN_PIXEL_SIZE.xy;
	float offset = sin(uv.y * time_speed + TIME) * 0.1;
	ALBEDO = base_color.rgb;
	ALPHA = base_color.a - offset;
}
"""
	
	# Apply the material to the mesh instance
	mesh_instance.material_override = material
	
	# Add the mesh instance as a child of this node
	add_child(mesh_instance)
	
	# Position the hazard strip in the hub room
	position = Vector3(0.0, 1.0, 0.0)
