extends "res://scripts/props/hub_locker.gd"

const OXIDE_RED := Color("#873538")
const DARK_ENAMEL := Color("#401e24")
const DULL_STEEL := Color("#73797c")
const PAINT_ROUGHNESS := 0.86
const STEEL_METALLIC := 0.65


func _ready() -> void:
	add_to_group("hub_lockers")
	super._ready()


func _add_box(size: Vector3, offset: Vector3, material: StandardMaterial3D) -> void:
	if material != null:
		material.roughness = PAINT_ROUGHNESS
		if size == DOOR_SIZE:
			material.albedo_color = OXIDE_RED
		elif size == HANDLE_SIZE:
			material.albedo_color = DULL_STEEL
			material.metallic = STEEL_METALLIC
		else:
			material.albedo_color = DARK_ENAMEL
	super._add_box(size, offset, material)
