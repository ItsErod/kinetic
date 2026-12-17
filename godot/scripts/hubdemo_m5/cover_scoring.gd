extends Node3D

@export var size: Vector3 = Vector3(2, 1, 2)
@export var score: int = 0

var cover_mesh: MeshInstance3D
var cover_material: StandardMaterial3D
var particles: CPUParticles3D

func _ready():
	# Set up the cover mesh
	var box_mesh = BoxMesh.new()
	box_mesh.size = size
	cover_mesh = MeshInstance3D.new()
	cover_mesh.mesh = box_mesh
	
	# Set up the emissive material
	cover_material = StandardMaterial3D.new()
	cover_material.emission_enabled = true
	cover_material.emission_color = Color(1.0, 0.25, 0.2)  # Red accent
	cover_mesh.material_override = cover_material
	
	# Set up the particles
	particles = CPUParticles3D.new()
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = size / 2
	particles.color_initial = Color(1.0, 0.25, 0.2)  # Red accent
	particles.lifetime = 1.0
	particles.speed_scale = 5.0
	
	# Add nodes to the scene
	add_child(cover_mesh)
	add_child(particles)

func update_score(new_score: int):
	score = new_score
	if score > 0:
		particles.visible = true
	else:
		particles.visible = false
