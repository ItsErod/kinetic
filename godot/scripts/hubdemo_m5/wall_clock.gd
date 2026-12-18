extends Node3D

@export var clock_radius: float = 0.5
@export var hand_length: float = 0.4

var rng: RandomNumberGenerator
var hour_pivot: Node3D
var minute_pivot: Node3D
var second_pivot: Node3D

func _ready():
	add_to_group("hubdemo_props")
	
	rng = RandomNumberGenerator.new()
	rng.seed = 1234
	
	# Create the clock rim
	var rim_mesh = TorusMesh.new()
	rim_mesh.inner_radius = 0.45
	rim_mesh.outer_radius = 0.55
	var rim_material = StandardMaterial3D.new()
	rim_material.albedo_color = Color(0.2, 0.2, 0.2)
	rim_material.metallic = 0.8
	rim_material.roughness = 0.75
	var rim_instance = MeshInstance3D.new()
	rim_instance.mesh = rim_mesh
	rim_instance.material_override = rim_material
	add_child(rim_instance)
	
	# Create the clock face
	var face_mesh = CylinderMesh.new()
	face_mesh.radius = 0.5
	face_mesh.height = 0.01
	var face_material = StandardMaterial3D.new()
	face_material.albedo_color = Color(0.8, 0.8, 0.8)
	face_material.metallic = 0.5
	face_material.roughness = 0.8
	var face_instance = MeshInstance3D.new()
	face_instance.mesh = face_mesh
	face_instance.material_override = face_material
	add_child(face_instance)
	
	# Create the hour hand
	var hour_hand_mesh = BoxMesh.new()
	hour_hand_mesh.size = Vector3(0.05, 0.01, hand_length)
	var hour_hand_material = StandardMaterial3D.new()
	hour_hand_material.albedo_color = Color(0.1, 0.1, 0.1)
	hour_hand_material.metallic = 0.8
	hour_hand_material.roughness = 0.75
	var hour_hand_instance = MeshInstance3D.new()
	hour_hand_instance.mesh = hour_hand_mesh
	hour_hand_instance.material_override = hour_hand_material
	hour_pivot = Node3D.new()
	hour_pivot.add_child(hour_hand_instance)
	add_child(hour_pivot)
	
	# Create the minute hand
	var minute_hand_mesh = BoxMesh.new()
	minute_hand_mesh.size = Vector3(0.04, 0.01, hand_length * 1.2)
	var minute_hand_material = StandardMaterial3D.new()
	minute_hand_material.albedo_color = Color(0.1, 0.1, 0.1)
	minute_hand_material.metallic = 0.8
	minute_hand_material.roughness = 0.75
	var minute_hand_instance = MeshInstance3D.new()
	minute_hand_instance.mesh = minute_hand_mesh
	minute_hand_instance.material_override = minute_hand_material
	minute_pivot = Node3D.new()
	minute_pivot.add_child(minute_hand_instance)
	add_child(minute_pivot)
	
	# Create the second hand
	var second_hand_mesh = BoxMesh.new()
	second_hand_mesh.size = Vector3(0.03, 0.01, hand_length * 1.5)
	var second_hand_material = StandardMaterial3D.new()
	second_hand_material.albedo_color = Color(0.8, 0.1, 0.1)
	second_hand_material.metallic = 0.8
	second_hand_material.roughness = 0.75
	var second_hand_instance = MeshInstance3D.new()
	second_hand_instance.mesh = second_hand_mesh
	second_hand_instance.material_override = second_hand_material
	second_pivot = Node3D.new()
	second_pivot.add_child(second_hand_instance)
	add_child(second_pivot)

func _process(delta: float):
	var time_dict = Time.get_time_dict_from_system()
	
	# Calculate angles for the hands
	var hour_angle = (time_dict.hour % 12 + time_dict.minute / 60.0) * 30.0
	var minute_angle = (time_dict.minute + time_dict.second / 60.0) * 6.0
	var second_angle = time_dict.second * 6.0
	
	# Set the rotations of the hands
	hour_pivot.rotation_y = deg_to_rad(hour_angle)
	minute_pivot.rotation_y = deg_to_rad(minute_angle)
	second_pivot.rotation_y = deg_to_rad(second_angle)
