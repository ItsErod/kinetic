extends AnimatableBody3D

@export var travel_height: float = 6.0
@export var speed: float = 3.0
@export var wait_time: float = 2.0

var target_position: Vector3
var moving_up: bool = true
var waiting: bool = false
var timer: Timer
var base_y: float = 0.0

func _ready() -> void:
	# Create the elevator platform
	var shape = BoxShape3D.new()
	shape.size = Vector3(3.0, 0.3, 3.0)
	var col := CollisionShape3D.new()
	col.shape = shape
	add_child(col)
	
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
	base_y = global_transform.origin.y
	target_position = global_transform.origin + Vector3.UP * travel_height
	
	# Create and set up the Area3D for player detection
	var area = Area3D.new()
	area.position = Vector3.UP * (0.3 / 2)
	var area_shape = BoxShape3D.new()
	area_shape.size = Vector3(3.0, 0.1, 3.0)
	var area_col := CollisionShape3D.new()
	area_col.shape = area_shape
	area.add_child(area_col)
	area.body_entered.connect(_on_body_entered)
	add_child(area)
	
	# Timer for waiting at each end
	timer = Timer.new()
	timer.wait_time = wait_time
	timer.one_shot = true
	timer.timeout.connect(_on_timer_timeout)
	add_child(timer)

func _physics_process(delta: float) -> void:
	if not waiting:
		var direction: float = 1.0 if moving_up else -1.0
		global_transform.origin += Vector3.UP * speed * delta * direction
		
		if moving_up and global_transform.origin.y >= target_position.y:
			moving_up = false
			waiting = true
			timer.start()
		elif not moving_up and global_transform.origin.y <= base_y:
			moving_up = true
			waiting = true
			timer.start()

func call_to(level: int) -> void:
	target_position = Vector3(global_transform.origin.x, base_y + level * travel_height, global_transform.origin.z)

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
	array[Mesh.ARRAY_VERTEX] = PackedVector3Array([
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
	array[Mesh.ARRAY_INDEX] = PackedInt32Array([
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
	array[Mesh.ARRAY_VERTEX] = PackedVector3Array([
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
	array[Mesh.ARRAY_INDEX] = PackedInt32Array([
		0, 1, 1, 2, 2, 3, 3, 0,
		4, 5, 5, 6, 6, 7, 7, 4
	])
	
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, array)
	return mesh

func create_emissive_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 10.0
	return material
