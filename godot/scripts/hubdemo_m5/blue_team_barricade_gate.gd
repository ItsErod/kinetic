extends Node3D
## Adds a blue barricade gate to the hub demo scene.

@export var gate_color: Color = Color(0.25, 0.55, 1.0, 1.0)
@export var gate_height: float = 2.0

func _ready() -> void:
	# Create the gate structure
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(1.0, gate_height, 0.2)
	
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = box_mesh
	mesh_instance.material_override = _create_material()
	add_child(mesh_instance)
	
	var collision_shape := CollisionShape3D.new()
	collision_shape.shape = BoxShape3D.new()
	collision_shape.shape.size = Vector3(1.0, gate_height, 0.2)
	add_child(collision_shape)
	
	# Position the gate
	mesh_instance.position.y = gate_height / 2.0
	collision_shape.position.y = gate_height / 2.0
	
	# Add to group for easy access
	add_to_group("blue_barricade_gate")


func _create_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = gate_color
	material.roughness = 0.8
	material.metallic = 0.2
	return material
