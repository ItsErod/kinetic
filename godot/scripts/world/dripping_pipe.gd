class_name DrippingPipe
extends Node3D
## Emits dripped at the pipe outlet; splashes appear only on raycast hits.

signal dripped(position: Vector3)

@export var interval_min: float = 0.8
@export var interval_max: float = 2.0
@export var drop_height: float = 2.0

const GRAVITY: float = 9.8

var _rng := RandomNumberGenerator.new()
var _remaining: float = 0.0


func _ready() -> void:
	_rng.randomize()
	_remaining = _next_interval()


func _next_interval() -> float:
	var minimum := maxf(0.01, minf(interval_min, interval_max))
	var maximum := maxf(minimum, maxf(interval_min, interval_max))
	return _rng.randf_range(minimum, maximum)


func _physics_process(delta: float) -> void:
	if is_queued_for_deletion() or not is_inside_tree():
		return
	_remaining -= delta
	if _remaining <= 0.0:
		_remaining = _next_interval()
		_emit_drop()


func _emit_drop() -> void:
	var outlet := global_position
	var distance := maxf(0.01, drop_height)
	var hit: Dictionary = {}
	var world := get_world_3d()
	if world != null and world.has_method("get_direct_space_state"):
		var space := world.direct_space_state
		if space != null and space.has_method("intersect_ray"):
			var query := PhysicsRayQueryParameters3D.create(
				outlet, outlet + Vector3.DOWN * distance)
			hit = space.intersect_ray(query)
	if hit.has("position") and hit["position"] is Vector3:
		distance = maxf(0.001, outlet.distance_to(hit["position"]))
	var travel_time := sqrt(2.0 * distance / GRAVITY)
	var drop := GPUParticles3D.new()
	drop.emitting = false
	drop.amount = 1
	drop.one_shot = true
	drop.explosiveness = 1.0
	drop.lifetime = maxf(0.01, travel_time)
	drop.local_coords = false
	drop.visibility_aabb = AABB(Vector3(-0.2, -distance - 0.2, -0.2),
		Vector3(0.4, distance + 0.4, 0.4))
	var motion := ParticleProcessMaterial.new()
	motion.direction = Vector3.DOWN
	motion.spread = 0.0
	motion.initial_velocity_min = 0.0
	motion.initial_velocity_max = 0.0
	motion.gravity = Vector3.DOWN * GRAVITY
	drop.process_material = motion
	var bead := SphereMesh.new()
	bead.radius = 0.012
	bead.height = 0.04
	bead.radial_segments = 8
	bead.rings = 4
	bead.material = _water_material()
	drop.draw_pass_1 = bead
	add_child(drop)
	drop.top_level = true
	drop.global_transform = Transform3D(Basis.IDENTITY, outlet)
	drop.restart()
	var flight := create_tween()
	flight.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	flight.tween_interval(travel_time)
	flight.tween_callback(_land_drop.bind(drop, hit))
	dripped.emit(outlet)


func _land_drop(drop: GPUParticles3D, hit: Dictionary) -> void:
	if is_instance_valid(drop) and not drop.is_queued_for_deletion():
		drop.queue_free()
	if is_queued_for_deletion() or not is_inside_tree():
		return
	if not hit.has("position") or not hit.has("normal"):
		return
	if not hit["position"] is Vector3 or not hit["normal"] is Vector3:
		return
	var normal: Vector3 = hit["normal"]
	if normal.length_squared() < 0.001:
		return
	normal = normal.normalized()
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.035
	torus.outer_radius = 0.045
	torus.rings = 16
	torus.ring_segments = 6
	ring.mesh = torus
	var material := _water_material()
	ring.material_override = material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	ring.top_level = true
	ring.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, normal)),
		hit["position"] + normal * 0.008)
	ring.scale = Vector3.ONE * 0.3
	var fade := create_tween()
	fade.set_parallel(true)
	fade.tween_property(ring, "scale", Vector3.ONE * 1.8, 0.25)
	fade.tween_property(material, "albedo_color:a", 0.0, 0.25)
	fade.chain().tween_callback(ring.queue_free)


func _water_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.65, 0.85, 1.0, 0.75)
	return material
