extends Node3D

@export var lamp_mesh: MeshInstance3D
@export var lamp_material: ShaderMaterial
@export var num_lamps: int = 10
@export var flicker_speed: float = 0.5
@export var flicker_intensity: float = 0.1

@onready var random = RandomNumberGenerator.new()

func _ready() -> void:
	random.randomize()
	for i in range(num_lamps):
		var lamp = create_lamp()
		add_child(lamp)
		position_lamp(lamp)

func create_lamp() -> MeshInstance3D:
	var lamp = MeshInstance3D.new()
	lamp.mesh = lamp_mesh.duplicate()
	lamp.material_override = lamp_material.duplicate()
	lamp.name = "Lamp_" + str(random.randi())
	return lamp

func position_lamp(lamp: MeshInstance3D) -> void:
	var position = Vector3(
		random.randf_range(-10.0, 10.0),
		0.0,
		random.randf_range(-10.0, 10.0)
	)
	lamp.global_transform.origin = position
	lamp.group_add("overcast_lamps")

func _process(delta: float) -> void:
	for lamp in get_tree().get_nodes_in_group("overcast_lamps"):
		if lamp is MeshInstance3D and lamp.material_override is ShaderMaterial:
			flicker_light(lamp.material_override, delta)

func flicker_light(material: ShaderMaterial, delta: float) -> void:
	var flicker_factor = random.randf_range(1.0 - flicker_intensity, 1.0 + flicker_intensity)
	material.set_shader_param("flicker", flicker_factor)
