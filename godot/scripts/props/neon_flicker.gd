extends Node3D

@export var size := Vector3(2.0, 0.4, 0.05)
@export var base_color := Color(0.1, 0.9, 1.0)
@export var seed := 0

var sign_mesh_instance: MeshInstance3D
var omni_light: OmniLight3D
var rng: RandomNumberGenerator
var next_flicker_time := 0.0
var light_on := true
var _flickering := false

func _ready() -> void:
	rng = RandomNumberGenerator.new()
	rng.seed = seed
	
	# Create the sign mesh
	sign_mesh_instance = MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	sign_mesh_instance.mesh = box_mesh
	sign_mesh_instance.material_override = create_sign_material(base_color)
	add_child(sign_mesh_instance)
	
	# Create the OmniLight3D
	omni_light = OmniLight3D.new()
	omni_light.energy = 1000.0
	omni_light.light_color = base_color
	add_child(omni_light)
	
	# Start the flickering process
	call_deferred("_start_flicker")
	
func _start_flicker() -> void:
	set_process(true)

func _process(delta: float) -> void:
	if _flickering:
		return
	if Time.get_ticks_msec() >= next_flicker_time:
		_flickering = true
		next_flicker_time = Time.get_ticks_msec() + rng.randi_range(2000, 8000)
		
		if rng.randf() < 0.1: # Occasional double flicker
			light_on = false
			set_emission_and_light_energy(light_on)
			await get_tree().create_timer(rng.randf_range(0.03, 0.12)).timeout
			set_emission_and_light_energy(not light_on)
			await get_tree().create_timer(rng.randf_range(0.03, 0.12)).timeout
		
		light_on = not light_on
		set_emission_and_light_energy(light_on)
		_flickering = false

func set_emission_and_light_energy(on: bool) -> void:
	var energy := 1.0 if on else 0.0
	sign_mesh_instance.material_override.set_shader_parameter("emission_energy", energy)
	omni_light.energy = 1000.0 if on else 0.0

func create_sign_material(base_color: Color) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded;

uniform vec4 base_color : source_color = vec4(0.1, 0.9, 1.0, 1.0);
uniform float emission_energy : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	ALBEDO = base_color.rgb;
	EMISSION = base_color.rgb * emission_energy;
}
"""
	
	var material := ShaderMaterial.new()
	material.shader = shader
	return material

func set_color(c: Color) -> void:
	base_color = c
	sign_mesh_instance.material_override.set_shader_parameter("base_color", c)
	omni_light.light_color = c
