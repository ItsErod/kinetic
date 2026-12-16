## This script loads a mesh and material, creates a mesh instance and a decal, and adds them to the scene.
extends Node3D

## Holds the file path for the mesh resource.
@export var mesh_resource_path: String = ""
## Holds the file path for the material resource.
@export var material_resource_path: String = ""

## Called when the node is added to the scene. Loads resources and creates visual elements.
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
