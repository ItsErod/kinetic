## Ceiling Fan Spin
extends Node3D

@export var spin_speed: float = 100.0
@export var blade_count: int = 3

func _ready():
	var fan_mesh = MeshInstance3D.new()
	add_child(fan_mesh)
	
	var mesh = CylinderMesh.new()
	mesh.radius_top = 0.1
	mesh.radius_bottom = 0.1
	mesh.height = 0.5
	fan_mesh.mesh = mesh
	
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.5, 0.5, 1.0)
	fan_mesh.material_override = material
	
	var blades = []
	for i in range(blade_count):
		var blade_mesh = MeshInstance3D.new()
		blade_mesh.mesh = CylinderMesh.new()
		blade_mesh.mesh.radius_top = 0.1
		blade_mesh.mesh.radius_bottom = 0.05
		blade_mesh.mesh.height = 1.0
		blade_mesh.rotation_degrees.y = i * (360 / blade_count)
		add_child(blade_mesh)
		blades.append(blade_mesh)

func _process(delta: float):
	for blade in get_children():
		if blade is MeshInstance3D:
			blade.rotation_degrees.y += spin_speed * delta
