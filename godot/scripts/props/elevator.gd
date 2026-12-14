extends AnimatableBody3D

@export var travel_height: float = 6.0
@export var speed: float = 3.0
@export var wait_time: float = 2.0

var target_position: Vector3
var moving_up: bool = true
var waiting: bool = false
var timer: Timer

func _ready() -> void:
	# Create the elevator platform
	var shape = BoxShape3D.new()
	shape.size = Vector3(3.0, 0.3, 3.0)
	collision_shape.shape = shape
	
	var mesh_instance = MeshInstance3D.new()
	var box_mesh = create_box_mesh(Vector3(3.0, 0.3, 3.0))
	mesh_instance.mesh = box_mesh
	add_child(mesh_instance)
	
	# Create an emissive edge strip
	var edge_strip = create_edge_strip_mesh(Vector3(3.0, 0.3, 3.0))
	var edge_mesh_instance = MeshInstance3D.new()
	edge_mesh_instance.mesh = edge_strip
	edge_mesh_instance.material_override = create_emissive_material(Color(1.0, 0.25, 0.2))
	add_child(edge_mesh_instance)
	
	# Set initial position and target
	target_position = global_transform.origin + Vector3.UP * travel_height
	
	# Create and set up the Area3D for player detection
	var area = Area3D.new()
	area.transform.origin = global_transform.origin + Vector3.UP * (0.3 / 2)
	var area_shape = BoxShape3D.new()
	area_shape.size = Vector3(3.0, 0.1, 3.0)
	area.collision_shape.shape = area_shape
	area.connect("body_entered", self, "_on_body_entered")
	add_child(area)
	
	# Timer for waiting at each end
	timer = Timer.new()
	timer.wait_time = wait_time
	timer.one_shot = true
	timer.connect("timeout", self, "_on_timer_timeout")
	add_child(timer)

func _process(delta: float) -> void:
	if not waiting:
		var direction = moving_up ? 1 : -1
		global_transform.origin += Vector3.UP * speed * delta * direction
		
		if moving_up and global_transform.origin.y >= target_position.y:
			moving_up = false
			waiting = true
			timer.start()
		elif not moving_up and global_transform.origin.y <= global_transform.origin.y - travel_height:
			moving_up = true
			waiting = true
			timer.start()

func call_to(level: int) -> void:
	target_position = global_transform.origin + Vector3.UP * level * travel_height

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		call_to(1) # Start the ride to level 1 when player stands on it

func _on_timer_timeout() -> void:
	waiting = false

func create_box_mesh(size: Vector3) -> ArrayMesh:
	var mesh = ArrayMesh.new()
	var array = []
	
	# Create vertices for a box
	array.resize(Mesh.ARRAY_MAX)
	array[Mesh.ARRAY_VERTEX] = PoolVector3Array([
		Vector3(-size.x / 2, -size.y / 2, -size.z / 2),
		Vector3(size.x / 2, -size.y / 2, -size.z / 2),
		Vector3(size.x / 2, size.y / 2, -size.z / 2),
		Vector3(-size.x / 2, size.y / 2, -size.z / 2),
		
		Vector3(-size.x / 2, -size.y / 2, size.z / 2),
		Vector3(size.x / 2, -size.y / 2, size.z / 2),
		Vector3(size.x / 2, size.y / 2, size.z / 2),
		Vector3(-size.x / 2, size.y / 2, size.z / 2)
	])
	
	# Create faces (triangles)
	array[Mesh.ARRAY_INDEX] = PoolIntArray([
		0, 1, 2, 2, 3, 0,
		4, 5, 6, 6, 7, 4,
		0, 1, 5, 5, 4, 0,
		1, 2, 6, 6, 5, 1,
		2, 3, 7, 7, 6, 2,
		3, 0, 4, 4, 7, 3
	])
	
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, array)
	return mesh

func create_edge_strip_mesh(size: Vector3) -> ArrayMesh:
	var mesh = ArrayMesh.new()
	var array = []
	
	# Create vertices for the edge strip
	array.resize(Mesh.ARRAY_MAX)
	array[Mesh.ARRAY_VERTEX] = PoolVector3Array([
		Vector3(-size.x / 2, -size.y / 2, -size.z / 2),
		Vector3(size.x / 2, -size.y / 2, -size.z / 2),
		Vector3(size.x / 2, size.y / 2, -size.z / 2),
		Vector3(-size.x / 2, size.y / 2, -size.z / 2),
		
		Vector3(-size.x / 2, -size.y / 2, size.z / 2),
		Vector3(size.x / 2, -size.y / 2, size.z / 2),
		Vector3(size.x / 2, size.y / 2, size.z / 2),
		Vector3(-size.x / 2, size.y / 2, size.z / 2)
	])
	
	# Create edges (lines)
	array[Mesh.ARRAY_INDEX] = PoolIntArray([
		0, 1, 1, 2, 2, 3, 3, 0,
		4, 5, 5, 6, 6, 7, 7, 4
	])
	
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, array)
	return mesh

func create_emissive_material(color: Color) -> ShaderMaterial:
	var material = ShaderMaterial.new()
	var shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, emissive;

uniform vec4 color : hint_color = vec4(1.0, 0.25, 0.2, 1.0);

void fragment() {
	ALBEDO = color.rgb;
	EMISSION = color.rgb * 10.0;
}
"""
	material.shader = shader
	material.set_shader_param("color", color)
	return material
