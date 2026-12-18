## Child of a Node3D in the hub scene; builds 3 sweeping searchlights in code.
extends Node3D

@export var positions: Array[Vector3] = [
	Vector3(-40, 14, 30),
	Vector3(40, 14, 30),
	Vector3(0, 16, -80),
]

var speed_scale: float = 1.0
var _enabled: bool = true
var _lights: Array[SpotLight3D] = []
var _beams: Array[MeshInstance3D] = []
var _yaw_speeds: Array[float] = []
var _yaw: Array[float] = []
var _pitch_phase: Array[float] = []
var _ready_done: bool = false


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_ready_done = true
	for i in range(positions.size()):
		var pos: Vector3 = positions[i]
		var holder := Node3D.new()
		holder.position = pos
		add_child(holder)

		var light := SpotLight3D.new()
		light.range = 120.0
		light.spot_angle = 7.0
		light.energy = 6.0
		light.volumetric_fog_energy = 2.0
		light.shadow_enabled = false
		light.light_color = Color(0.85, 0.9, 1.0)
		holder.add_child(light)
		_lights.append(light)

		var beam := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.05
		cyl.bottom_radius = 3.0
		cyl.height = 60.0
		beam.mesh = cyl
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.albedo_color = Color(0.7, 0.8, 1.0, 0.12)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		cyl.material = mat
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.position = Vector3(0, -30, 0)
		holder.add_child(beam)
		_beams.append(beam)

		_yaw_speeds.append(TAU / randf_range(22.0, 34.0))
		_yaw.append(randf() * TAU)
		_pitch_phase.append(randf() * TAU)


func set_enabled(v: bool) -> void:
	_enabled = v
	for i in range(_lights.size()):
		_lights[i].visible = v
		_beams[i].visible = v


func _process(delta: float) -> void:
	if not _ready_done or not _enabled:
		return
	var dt: float = delta * speed_scale
	for i in range(_lights.size()):
		_yaw[i] = fmod(_yaw[i] + _yaw_speeds[i] * dt, TAU)
		var pitch: float = deg_to_rad(32.5) + deg_to_rad(7.5) * sin(_pitch_phase[i] + _yaw[i] * 0.5)
		_lights[i].rotation = Vector3(-pitch, _yaw[i], 0.0)
		_beams[i].rotation = Vector3(-pitch, _yaw[i], 0.0)
