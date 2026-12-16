extends Node3D

@export var mesh_resource_path: String = ""
@export var material_resource_path: String = ""

func _ready() -> void:
	if mesh_resource_path == "":
		push_error("Mesh resource path is empty.")
		return
	
	if material_resource_path == "":
		push_error("Material resource path is empty.")
		return
	
	var mesh := ResourceLoader.load(mesh_resource_path)
	if mesh == null:
		push_error("Failed to load mesh from path: " + mesh_resource_path)
		return
	
	var material := ResourceLoader.load(material_resource_path)
	if material == null:
		push_error("Failed to load material from path: " + material_resource_path)
		return
	
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = mesh
	add_child(mesh_instance)
	
	var decal := Decal.new()
	decal.size = Vector3(5, 5, 5)  # Adjust size as needed
	decal.texture = material
	decal.cull_mask = 1 << get_world_3d().get_environment().render_unprocessed.get_layer_mask()
	add_child(decal)
	
	self.add_to_group("hub_props")
