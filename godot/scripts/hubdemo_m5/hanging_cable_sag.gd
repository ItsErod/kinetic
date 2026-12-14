extends Node3D

@export var start: Vector3 = Vector3(0, 3, 0)
@export var end: Vector3 = Vector3(6, 3, 0)
@export var sag: float = 0.6
@export var cable_thicknesses: Array = [0.1, 0.2, 0.3]

var rng: RandomNumberGenerator

func _ready():
	add_to_group("hubdemo_props")
	
	rng = RandomNumberGenerator.new()
	rng.seed = 1234
	
	_build_cable_bundle()

func _build_cable_bundle():
	var cable_count = cable_thicknesses.size()
	
	for i in range(cable_count):
		var thickness = cable_thicknesses[i]
		_build_cable(start, end, sag, thickness)

func _build_cable(start: Vector3, end: Vector3, sag: float, thickness: float):
	var segments = 16
	var cable_length = start.distance_to(end)
	var segment_length = cable_length / segments
	
	for j in range(segments):
		var t = float(j) / segments
		var position = _calculate_parabola_point(start, end, sag, t)
		
		var next_position: Vector3
		if j < segments - 1:
			next_position = _calculate_parabola_point(start, end, sag, float(j + 1) / segments)
		else:
			next_position = position
		
		var direction = (next_position - position).normalized()
		
		var cylinder_mesh = CylinderMesh.new()
		cylinder_mesh.radius = thickness / 2
		cylinder_mesh.height = segment_length
		
		var mesh_instance = MeshInstance3D.new()
		mesh_instance.mesh = cylinder_mesh
		mesh_instance.transform.origin = position
		
		var basis = Basis.looking_at(direction, Vector3.UP)
		basis.rotate(Vector3.RIGHT, deg_to_rad(90))
		mesh_instance.transform.basis = basis
		
		add_child(mesh_instance)
		
func _calculate_parabola_point(start: Vector3, end: Vector3, sag: float, t: float) -> Vector3:
	var mid = (start + end) / 2
	var direction = (end - start).normalized()
	
	var x = lerp(start.x, end.x, t)
	var y = mid.y - (sag * t * (1 - t))
	var z = lerp(start.z, end.z, t)
	
	return Vector3(x, y, z) + direction * sag
