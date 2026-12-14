extends Node3D

@export var fire_point_position = Vector3(0, 2, 0)
@export var extinguisher_position = Vector3(1.5, 2, 0)
@export var first_aid_box_position = Vector3(-1.5, 2, 0)

@onready var rng = RandomNumberGenerator.new()

func _ready():
	rng.seed = 1234
	add_to_group("hubdemo_props")
	
	# Fire Point
	var fire_point = create_label3d("FIRE POINT", Vector3(0, 2.5, 0), Color(1.0, 1.0, 1.0))
	add_child(fire_point)
	
	# Red Cabinet Frame
	var cabinet = create_box_mesh(Vector3(2, 1, 0.5), Color(0.55, 0.12, 0.1))
	add_child(cabinet)
	
	# Fire Extinguisher
	var extinguisher_cylinder = create_cylinder_mesh(Vector3(0.5, 1, 0.5), Color(0.2, 0.2, 0.2))
	extinguisher_cylinder.transform.origin = extinguisher_position
	add_child(extinguisher_cylinder)
	
	var extinguisher_dome = create_sphere_mesh(Vector3(0.5, 0.5, 0.5), Color(0.2, 0.2, 0.2))
	extinguisher_dome.transform.origin = extinguisher_position + Vector3(0, 1.5, 0)
	add_child(extinguisher_dome)
	
	var extinguisher_nozzle = create_cylinder_mesh(Vector3(0.1, 0.5, 0.1), Color(0.2, 0.2, 0.2))
	extinguisher_nozzle.transform.origin = extinguisher_position + Vector3(0, 1.75, 0)
	extinguisher_nozzle.transform.basis.rotate(Vector3(1, 0, 0), deg_to_rad(-90))
	add_child(extinguisher_nozzle)
	
	var extinguisher_handle = create_box_mesh(Vector3(0.5, 0.1, 0.1), Color(0.2, 0.2, 0.2))
	extinguisher_handle.transform.origin = extinguisher_position + Vector3(0, 1.25, 0)
	add_child(extinguisher_handle)
	
	# First Aid Box
	var first_aid_box = create_box_mesh(Vector3(0.5, 0.5, 0.2), Color(0.8, 0.8, 0.8))
	first_aid_box.transform.origin = first_aid_box_position
	add_child(first_aid_box)
	
	var cross_top = create_box_mesh(Vector3(0.1, 0.2, 0.1), Color(1.0, 0.25, 0.2))
	cross_top.transform.origin = first_aid_box_position + Vector3(0, 0.25, 0)
	cross_top.transform.basis.rotate(Vector3(1, 0, 0), deg_to_rad(-90))
	add_child(cross_top)
	
	var cross_bottom = create_box_mesh(Vector3(0.2, 0.1, 0.1), Color(1.0, 0.25, 0.2))
	cross_bottom.transform.origin = first_aid_box_position + Vector3(0, 0.25, 0)
	cross_bottom.transform.basis.rotate(Vector3(1, 0, 0), deg_to_rad(-90))
	cross_bottom.transform.basis.rotate(Vector3(0, 1, 0), deg_to_rad(-90))
	add_child(cross_bottom)

func create_box_mesh(size: Vector3, color: Color) -> MeshInstance3D:
	var box = BoxMesh.new()
	box.size = size
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.75
	var mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = box
	mesh_instance.material_override = mat
	return mesh_instance

func create_cylinder_mesh(size: Vector3, color: Color) -> MeshInstance3D:
	var cylinder = CylinderMesh.new()
	cylinder.radius = size.x
	cylinder.height = size.y
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.75
	var mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = cylinder
	mesh_instance.material_override = mat
	return mesh_instance

func create_sphere_mesh(size: Vector3, color: Color) -> MeshInstance3D:
	var sphere = SphereMesh.new()
	sphere.radius = size.x
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.75
	var mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = sphere
	mesh_instance.material_override = mat
	return mesh_instance

func create_label3d(text: String, position: Vector3, color: Color) -> Label3D:
	var label = Label3D.new()
	label.text = text
	label.color = color
	label.transform.origin = position
	return label
