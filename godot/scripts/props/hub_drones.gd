extends Node3D
## Spawns and manages hub drones with simple cube meshes. Groups: 'hub_drones'.

@export var drone_count: int = 5
@export var drone_speed: float = 1.0

var drones: Array[Node3D] = []

func _ready() -> void:
	add_to_group("hub_drones")
	
	for i in range(drone_count):
		var drone := Node3D.new()
		drone.name = "Drone_" + str(i)
		
		var mesh_instance := MeshInstance3D.new()
		mesh_instance.name = "DroneMesh"
		
		var cube_mesh := BoxMesh.new()
		cube_mesh.size = Vector3(0.5, 0.5, 0.5)
		mesh_instance.mesh = cube_mesh
		
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.8, 0.8, 0.9)
		mesh_instance.material_override = material
		
		drone.add_child(mesh_instance)
		
		drone.position = Vector3(
			randf_range(-10.0, 10.0),
			randf_range(2.0, 5.0),
			randf_range(-10.0, 10.0)
		)
		
		add_child(drone)
		drones.append(drone)

func _process(delta: float) -> void:
	for drone in drones:
		if drone == null:
			continue
			
		var target_pos := Vector3(
			randf_range(-15.0, 15.0),
			randf_range(1.0, 6.0),
			randf_range(-15.0, 15.0)
		)
		
		drone.position = drone.position.lerp(target_pos, delta * drone_speed * 0.1)
		drone.rotate_y(delta * 0.2)
