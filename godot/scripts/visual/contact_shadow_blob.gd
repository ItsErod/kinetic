class_name ContactShadowBlob
extends Decal
## Procedural contact shadow with optional ground-distance fading.

const BASE_ALPHA: float = 0.55
const FADE_HEIGHT: float = 1.5
const RAY_OFFSET: float = 0.05

@export var fade_with_height: bool = true

var _radius: float = 0.6


func _ready() -> void:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(0.0, 0.0, 0.0, 1.0))
	gradient.add_point(0.5, Color(0.0, 0.0, 0.0, 0.35))
	gradient.set_color(gradient.get_point_count() - 1, Color(0.0, 0.0, 0.0, 0.0))
	var gradient_texture: GradientTexture2D = GradientTexture2D.new()
	gradient_texture.gradient = gradient
	gradient_texture.width = 128
	gradient_texture.height = 128
	gradient_texture.fill = GradientTexture2D.FILL_RADIAL
	gradient_texture.fill_from = Vector2(0.5, 0.5)
	gradient_texture.fill_to = Vector2(1.0, 0.5)
	texture_albedo = gradient_texture
	size = Vector3(1.2, 2.0, 1.2)
	set_radius(_radius)
	cull_mask = 1
	modulate = Color(1.0, 1.0, 1.0, BASE_ALPHA)


func set_radius(r: float) -> void:
	if not is_finite(r):
		return
	_radius = maxf(r, 0.001)
	size = Vector3(_radius * 2.0, 2.0, _radius * 2.0)


func _physics_process(_delta: float) -> void:
	if not fade_with_height:
		modulate.a = BASE_ALPHA
		return
	modulate.a = 0.0
	var parent_node: Node3D = get_parent() as Node3D
	if parent_node == null or not parent_node.is_inside_tree():
		return
	if not parent_node.has_method("get_world_3d"):
		return
	var world: World3D = parent_node.get_world_3d()
	if world == null:
		return
	var space_state: PhysicsDirectSpaceState3D = world.direct_space_state
	if space_state == null or not space_state.has_method("intersect_ray"):
		return
	var origin: Vector3 = parent_node.global_position
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		origin + Vector3.UP * RAY_OFFSET,
		origin + Vector3.DOWN * (FADE_HEIGHT + RAY_OFFSET),
		1
	)
	var excluded: Array[RID] = []
	var ancestor: Node = parent_node
	while ancestor != null:
		var body: CollisionObject3D = ancestor as CollisionObject3D
		if body != null and body.has_method("get_rid"):
			excluded.append(body.get_rid())
		ancestor = ancestor.get_parent()
	query.exclude = excluded
	var hit: Dictionary = space_state.intersect_ray(query)
	if not hit.has("position") or not hit["position"] is Vector3:
		return
	var ground_position: Vector3 = hit["position"]
	var distance_from_ground: float = maxf(0.0, origin.y - ground_position.y)
	var opacity: float = clampf(1.0 - distance_from_ground / FADE_HEIGHT, 0.0, 1.0)
	modulate.a = BASE_ALPHA * opacity
