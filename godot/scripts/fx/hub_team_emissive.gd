extends Node3D
## Direct mesh children can override the default team with team_red or team_blue.

const RED := Color("#ff2a3a")
const BLUE := Color("#2a7bff")

@export var team_color: Color = RED:
	set(value):
		team_color = value
		if is_node_ready():
			_apply_materials()

var red_material: StandardMaterial3D
var blue_material: StandardMaterial3D


func _ready() -> void:
	add_to_group("hub_fx")
	red_material = _make_material(RED)
	blue_material = _make_material(BLUE)
	_apply_materials()


func _make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	return material


func _apply_materials() -> void:
	var default_material := blue_material if team_color.b > team_color.r else red_material
	for child in get_children():
		if child is MeshInstance3D:
			if child.is_in_group("team_red"):
				child.material_override = red_material
			elif child.is_in_group("team_blue"):
				child.material_override = blue_material
			else:
				child.material_override = default_material
