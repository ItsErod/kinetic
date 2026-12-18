class_name LiftPlatform
extends AnimatableBody3D

signal arrived(top: bool)

## Heights are relative to the platform's parent.
@export var bottom_y: float = 0.0
@export var top_y: float = 4.0
@export var speed: float = 3.0

const PLATFORM_SIZE := Vector3(4.0, 0.3, 4.0)
const BOARDING_TIME: float = 0.5
const END_PAUSE: float = 2.0

var _sensor: Area3D
var _rider_times: Dictionary = {}
var _moving: bool = false
var _requested: bool = false
var _target_top: bool = true
var _pause_remaining: float = 0.0


func _ready() -> void:
	sync_to_physics = true
	position.y = bottom_y
	if get_child_count() == 0:
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = PLATFORM_SIZE
		collision.shape = shape
		add_child(collision)
		var visual := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = PLATFORM_SIZE
		visual.mesh = box
		add_child(visual)

	_sensor = Area3D.new()
	_sensor.name = "BoardingSensor"
	_sensor.collision_layer = 0
	_sensor.collision_mask = 0xFFFFFFFF
	_sensor.monitorable = false
	var sensor_collision := CollisionShape3D.new()
	var sensor_shape := BoxShape3D.new()
	sensor_shape.size = Vector3(3.9, 0.3, 3.9)
	sensor_collision.shape = sensor_shape
	sensor_collision.position.y = 0.3
	_sensor.add_child(sensor_collision)
	add_child(_sensor)


## Repeated calls during travel do not reverse or queue another trip.
func call_lift() -> void:
	if not _moving:
		_requested = true


func _physics_process(delta: float) -> void:
	if not _moving:
		_update_riders(delta)
		if _pause_remaining > 0.0:
			_pause_remaining = maxf(0.0, _pause_remaining - delta)
			return
		if not _requested or speed <= 0.0 or is_equal_approx(bottom_y, top_y):
			return
		_requested = false
		_moving = true
		_rider_times.clear()

	var destination: float = top_y if _target_top else bottom_y
	position.y = move_toward(position.y, destination, maxf(speed, 0.0) * delta)
	if position.y == destination:
		var reached_top: bool = _target_top
		_moving = false
		_target_top = not _target_top
		_pause_remaining = END_PAUSE
		arrived.emit(reached_top)


func _update_riders(delta: float) -> void:
	if not is_instance_valid(_sensor):
		_rider_times.clear()
		return
	var current_riders: Dictionary = {}
	for body in _sensor.get_overlapping_bodies():
		if not is_instance_valid(body) or body == self:
			continue
		if not body.is_in_group("player"):
			continue
		var rider_id: int = body.get_instance_id()
		var elapsed: float = float(_rider_times.get(rider_id, 0.0)) + delta
		current_riders[rider_id] = minf(elapsed, BOARDING_TIME)
		if elapsed >= BOARDING_TIME:
			call_lift()
	_rider_times = current_riders
