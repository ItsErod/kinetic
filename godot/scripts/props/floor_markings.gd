## This script applies color patterns to floor meshes in a 3D scene.
extends Node3D

## Holds the pattern type for coloring the floors.
@export var pattern: String = "stripe"
## Controls the size of the pattern elements on the floor.
@export var size: float = 2.0

## Stores predefined team colors for use in patterns.
const TEAM_COLORS := [
	Color(0.25, 0.55, 1.0),  # Blue
	Color(1.0, 0.25, 0.2)   # Red
]

## Initializes the script and applies color markings to all floor nodes.
func _ready() -> void:
	var floors = get_tree().get_nodes_in_group("floor")
	for floor in floors:
		if floor is MeshInstance3D:
			_add_floor_markings(floor)

## Adds color markings to a specific floor mesh instance.
func _add_floor_markings(floor: MeshInstance3D) -> void:
	var mesh = floor.mesh as ArrayMesh
	if not mesh:
		return
	
	var surface_count = mesh.get_surface_count()
	for i in range(surface_count):
		var primitive_type = mesh.surface_get_primitive_type(i)
		if primitive_type == Mesh.PRIMITIVE_TRIANGLES:
			var arrays = mesh.surface_get_arrays(i)
			var vertices = arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
			var colors = arrays[Mesh.ARRAY_COLOR] as PackedColorArray
			
			if vertices.size() == 0 or colors.size() == 0:
				continue
			
			var new_colors = PackedColorArray()
			for j in range(vertices.size()):
				var vertex = vertices[j]
				var color = _calculate_color(vertex)
				new_colors.append(color)
			
			arrays[Mesh.ARRAY_COLOR] = new_colors
			mesh.surface_update_arrays(i, [arrays])
	
	floor.queue_redraw()

## Determines the color for a vertex using the stripe pattern.
func _calculate_color(vertex: Vector3) -> Color:
	match pattern:
		"stripe":
			return _stripe_pattern(vertex)
		"dots":
			return _dots_pattern(vertex)
		_:
			return TEAM_COLORS[0]

func _stripe_pattern(vertex: Vector3) -> Color:
	var stripe_width = size / 2.0
	var x_offset = fmod(vertex.x, size * 2.0)
	if x_offset < stripe_width:
		return TEAM_COLORS[0]
	else:
		return TEAM_COLORS[1]

func _dots_pattern(vertex: Vector3) -> Color:
	var dot_radius = size / 4.0
	var distance = sqrt(vertex.x * vertex.x + vertex.z * vertex.z)
	if distance < dot_radius:
		return TEAM_COLORS[0]
	elif distance < dot_radius * 2:
		return TEAM_COLORS[1]
	else:
		return Color(0.06, 0.07, 0.09)  # Dark background
