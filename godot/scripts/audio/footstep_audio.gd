extends Node

@export var step_interval: float = 0.42
@export var min_speed: float = 1.5
@export var max_speed: float = 5.0

@onready var player: CharacterBody3D = get_tree().get_first_node_in_group("player")
@onready var audio_stream_generator: AudioStreamGenerator = AudioStreamGenerator.new()
@onready var audio_player: AudioStreamPlayer = AudioStreamPlayer.new()

var last_step_time: float = 0.0
var current_surface: String = "concrete"

func _ready() -> void:
	if player == null:
		return
	
	add_child(audio_player)
	audio_player.stream = audio_stream_generator
	
	set_process(true)
	
	# Register input action for sprinting
	if not InputMap.has_action("sprint"):
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_SHIFT
		InputMap.add_action("sprint")
		InputMap.action_add_event("sprint", ev)
	
	# Connect player's floor contact signal if available
	if player.has_signal("floor_entered"):
		player.connect("floor_entered", _on_floor_entered)
	if player.has_signal("floor_exited"):
		player.connect("floor_exited", _on_floor_exited)
	
	# Initial surface check
	check_surface()

func _process(delta: float) -> void:
	if player == null or not player.is_on_floor() or player.velocity.length() < min_speed:
		return
	
	var current_time: float = Time.get_ticks_msec() / 1000.0
	if current_time - last_step_time >= step_interval:
		last_step_time = current_time
		check_surface()
		var speed_factor: float = clamp(player.velocity.length() / max_speed, 0.0, 1.0)
		play_step(current_surface, speed_factor)

func _on_floor_entered(_floor: Node) -> void:
	check_surface()

func _on_floor_exited(_floor: Node) -> void:
	current_surface = "concrete"

func check_surface() -> void:
	if player == null or not player.is_inside_tree():
		return
	var world: World3D = player.get_world_3d()
	if world == null:
		return
	
	var ray_length: float = 0.3
	var ray_origin: Vector3 = player.global_transform.origin
	var space_state: PhysicsDirectSpaceState3D = world.direct_space_state
	var query := PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + Vector3.DOWN * (ray_length + 1.0))
	query.exclude = [player.get_rid()]
	var result: Dictionary = space_state.intersect_ray(query)
	if result.is_empty():
		return
	var collider = result.get("collider")
	if collider == null or not (collider is Node):
		return
	var surface = collider.get_meta("surface", null)
	if surface != null:
		current_surface = str(surface)
	elif collider.is_in_group("surface_metal"):
		current_surface = "metal"
	elif collider.is_in_group("surface_concrete"):
		current_surface = "concrete"
	elif collider.is_in_group("surface_wet"):
		current_surface = "wet"

func play_step(surface: String, speed_factor: float = 1.0) -> void:
	if audio_player == null or not audio_player.is_inside_tree():
		return
	
	# Filtered noise burst, shaped per surface
	var cutoff_hz: float = 10000.0
	var burst_length: float = 0.1
	if surface == "metal":
		cutoff_hz = 15000.0
	elif surface == "wet":
		cutoff_hz = 5000.0
		burst_length = 0.2
	elif surface == "concrete":
		cutoff_hz = 2000.0
	
	# Adjust volume based on speed
	var volume_db: float = -10.0 + (speed_factor * 10.0)
	var amp: float = db_to_linear(volume_db)
	
	if not audio_player.playing:
		audio_player.play()
	var playback = audio_player.get_stream_playback()
	if playback == null or not (playback is AudioStreamGeneratorPlayback):
		return
	var mix_rate: float = audio_stream_generator.mix_rate
	var frames: int = mini(int(burst_length * mix_rate), playback.get_frames_available())
	var alpha: float = clamp(TAU * cutoff_hz / mix_rate, 0.0, 1.0)
	var lp: float = 0.0
	for i in frames:
		var env: float = 1.0 - float(i) / float(maxi(frames, 1))
		lp += alpha * (randf_range(-1.0, 1.0) - lp)
		var v: float = lp * env * env * amp
		playback.push_frame(Vector2(v, v))
