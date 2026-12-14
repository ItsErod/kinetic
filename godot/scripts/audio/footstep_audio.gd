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
	if player.has_method("is_on_floor"):
		player.connect("floor_entered", self, "_on_floor_entered")
		player.connect("floor_exited", self, "_on_floor_exited")
	
	# Initial surface check
	check_surface()

func _process(delta: float) -> void:
	if player == null or not player.is_on_floor() or player.velocity.length() < min_speed:
		return
	
	var current_time = get_tree().time
	if current_time - last_step_time >= step_interval:
		last_step_time = current_time
		var speed_factor = clamp(player.velocity.length() / max_speed, 0.0, 1.0)
		play_step(current_surface, speed_factor)

func _on_floor_entered(floor: Node) -> void:
	check_surface()

func _on_floor_exited(floor: Node) -> void:
	current_surface = "concrete"

func check_surface() -> void:
	if player == null:
		return
	
	var ray_length: float = 0.3
	var ray_origin: Vector3 = player.global_transform.origin + Vector3.DOWN * ray_length
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	
	var result := space_state.intersect_ray(ray_origin, ray_origin + Vector3.DOWN * ray_length)
	if result.collider != null:
		var surface = result.collider.get_meta("surface")
		if surface != null:
			current_surface = surface
		else:
			var groups = result.collider.groups
			if "surface_metal" in groups:
				current_surface = "metal"
			elif "surface_concrete" in groups:
				current_surface = "concrete"
			elif "surface_wet" in groups:
				current_surface = "wet"
	
	print("Surface changed to: ", current_surface)

func play_step(surface: String, speed_factor: float = 1.0) -> void:
	if audio_player == null:
		return
	
	var generator = audio_stream_generator
	generator.clear_all_peaks()
	
	var noise = AudioStreamGeneratorNoise.new()
	noise.noise_type = AudioStreamGeneratorNoise.NOISE_TYPE_WHITE
	
	var filter = AudioEffectFilter.new()
	filter.cutoff_hz = 10000.0
	filter.resonance_db = 0.0
	
	var burst_length: float = 0.1
	var burst_start: float = 0.0
	var burst_end: float = burst_start + burst_length
	
	var peak = AudioStreamGeneratorPeak.new()
	peak.start_time = burst_start
	peak.end_time = burst_end
	peak.stream = noise
	peak.volume_db = 0.0
	peak.filter = filter
	
	generator.add_peak(peak)
	
	if surface == "metal":
		filter.cutoff_hz = 15000.0
		filter.resonance_db = 6.0
	elif surface == "wet":
		filter.cutoff_hz = 5000.0
		filter.resonance_db = -6.0
		burst_length = 0.2
		burst_end = burst_start + burst_length
		peak.end_time = burst_end
	elif surface == "concrete":
		filter.cutoff_hz = 2000.0
		filter.resonance_db = -3.0
	
	# Adjust volume based on speed
	peak.volume_db = -10.0 + (speed_factor * 10.0)
	
	audio_player.play()
