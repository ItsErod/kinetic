## Autoload this script as SkylightLightCard in the project settings.

extends Node3D

@export var size: Vector2 = Vector2(6, 3)
@export var energy: float = 3.0
@export var cone_angle: float = 60.0
@export var tint: Color = Color(0.8, 0.85, 0.95)

@onready var plane_mesh: MeshInstance3D = $PlaneMesh
@onready var spot_light: SpotLight3D = $SpotLight

func _ready():
	if plane_mesh:
		var quad := PlaneMesh.new()
		quad.size = size
		plane_mesh.mesh = quad
		
	if spot_light:
		spot_light.energy = energy
		spot_light.angle_max = deg_to_rad(cone_angle)
		spot_light.color = tint
		spot_light.shadow_enabled = true
		spot_light.range = 14.0

func set_energy(v: float):
	if spot_light:
		spot_light.energy = v
