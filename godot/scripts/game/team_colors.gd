extends RefCounted

## Constants for team colors
const RED := Color(1.0, 0.18, 0.12)
## Represents the color blue used for one of the teams.
const BLUE := Color(0.2, 0.5, 1.0)

## Returns the color for a given team string
static func color_for(team: String) -> Color:
	match team:
		"red":
			return RED
		"blue":
			return BLUE
		_:
			return Color.WHITE

## Applies a team color to a mesh instance's material
static func apply_to_mesh(mesh: MeshInstance3D, team: String, emission: float = 2.0) -> void:
	if not mesh.has_node("Mesh"):
		return
	
	var material := mesh.get_material_override()
	if material == null or material is not StandardMaterial3D:
		material = StandardMaterial3D.new()
	
	var new_mat := material.duplicate() as StandardMaterial3D
	new_mat.albedo_color = color_for(team).darkened(0.5)
	new_mat.emission_enabled = true
	new_mat.emission_color = color_for(team)
	new_mat.emission_energy = emission
	
	mesh.material_override = new_mat

## Creates an OmniLight3D with a specified team color
static func make_light(team: String, energy: float = 3.0, range_m: float = 8.0) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.energy = energy
	light.range = range_m
	light.light_color = color_for(team)
	return light

## Returns the opposite team string
static func other(team: String) -> String:
	match team:
		"red":
			return "blue"
		"blue":
			return "red"
		_:
			return ""
