extends Node3D

@export var size: Vector3 = Vector3(1, 1, 1)
@export var health: int = 100

@onready var mesh_instance: MeshInstance3D = $MeshInstance
@onready var particles: CPUParticles3D = $Particles

func _ready():
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh_instance.mesh = box_mesh
	
	var wood_material := StandardMaterial3D.new()
	wood_material.albedo_color = Color(0.8, 0.6, 0.4)
	mesh_instance.material_override = wood_material
	
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.lifetime = 0.5
	particles.speed = 2.0
	particles.color_ramp.interpolate = true
	
	set_process_input(true)

func _input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		take_damage(10)
		particles.one_shot = true
		particles.emit()

func take_damage(amount: int):
	health -= amount
	if health <= 0:
		queue_free()
