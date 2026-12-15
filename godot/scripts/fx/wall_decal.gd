## Autoload this script as "WallDecal" in the project settings.

extends Node3D

@export var decal_texture: Texture2D
@export var decal_size: Vector3 = Vector3(1, 1, 0.1)
@export var decal_material: ShaderMaterial

func _ready():
	if not InputMap.has_action("fire"):
		InputMap.add_action("fire")
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	if not InputMap.action_has_event("fire", ev):
		InputMap.action_add_event("fire", ev)
	
	add_to_group("wall_decals")

func _input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var ray_params = PhysicsRayQueryParameters3D.new()
		ray_params.from = get_global_transform().origin
		ray_params.to = get_global_transform().basis.z * 1000 + get_global_transform().origin
		
		var ray = get_world_3d().direct_space_state.intersect_ray(ray_params)
		if ray:
			var position = ray.position
			var normal = ray.normal
			
			var decal = Decal.new()
			decal.texture = decal_texture
			decal.size = decal_size
			decal.material_override = decal_material
			
			var basis = Basis(normal).rotated(Vector3.UP, deg_to_rad(90))
			basis.orthonormalize()
			
			decal.transform.origin = position
			decal.transform.basis = basis
			
			add_child(decal)
