extends StaticBody3D

const Fan = preload("res://scripts/props/updraft_fan.gd")
const GRILLE_HEIGHT := Fan.HOUSING_H + Fan.RIM_H * 0.5
const BAR_WIDTH := 0.045
const BAR_PAIRS := 5
const GRILLE_COLOR := Color("#52727b")

@export var fan_texture: Texture2D


func _ready() -> void:
	add_to_group("hub_props")

	var fan := Fan.new()
	add_child(fan)

	var shape := CylinderShape3D.new()
	shape.radius = fan.radius + Fan.HOUSING_WALL
	shape.height = GRILLE_HEIGHT
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = shape.height * 0.5
	add_child(collision)

	# Span the opening with a stationary grille above the rotating blades.
	var material := StandardMaterial3D.new()
	if fan_texture != null:
		material.albedo_texture = fan_texture
	else:
		material.albedo_color = GRILLE_COLOR

	var spacing := fan.radius / (BAR_PAIRS + 1)
	for i in range(-BAR_PAIRS, BAR_PAIRS + 1):
		var offset := i * spacing
		var half_length := sqrt(fan.radius * fan.radius - offset * offset)
		var mesh := BoxMesh.new()
		mesh.size = Vector3(half_length * 2.0, Fan.RIM_H, BAR_WIDTH)
		mesh.material = material
		var bar := MeshInstance3D.new()
		bar.mesh = mesh
		bar.position = Vector3(0.0, Fan.HOUSING_H, offset)
		add_child(bar)
