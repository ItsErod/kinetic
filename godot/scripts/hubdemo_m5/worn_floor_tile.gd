## Autoload this script as WornFloorTile

extends Node3D

@export var tile_size: float = 1.0
@export var tile_color: Color = Color(0.4, 0.3, 0.2)
@export var tile_texture: Texture2D = null

func _ready():
	# Create a plane mesh
	var plane_mesh := PlaneMesh.new()
	plane_mesh.size = Vector2(tile_size, tile_size)
	
	# Create a mesh instance
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = plane_mesh
	
	# Create a material
	var material := StandardMaterial3D.new()
	material.albedo_color = tile_color
	
	# Create a texture if none provided
	if tile_texture == null:
		var texture = ImageTexture.new()
		var image = Image.new()
		
		image.create_from_color(1, Vector2(tile_size, tile_size), Color(0.4, 0.3, 0.2))
		image.draw_rect(Rect2(Vector2(0, 0), Vector2(tile_size, tile_size)), Color(0.5, 0.4, 0.3), false)
		image.draw_rect(Rect2(Vector2(0, 0), Vector2(tile_size, tile_size)), Color(0.6, 0.5, 0.4), false)
		
		texture.create_from_image(image)
		material.albedo_texture = texture
	else:
		material.albedo_texture = tile_texture
	
	# Assign the material to the mesh instance
	mesh_instance.material_override = material
	
	# Add the mesh instance as a child
	add_child(mesh_instance)
