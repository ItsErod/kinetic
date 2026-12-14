extends Node3D

@export var transition_duration: float = 0.2
@export var blend_time: float = 0.1

@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var character_body: CharacterBody3D = $CharacterBody3D

enum States {
	IDLE,
	RUNNING,
	JUMPING,
	SLIDING,
	WALLRUNNING
}

var current_state: States = States.IDLE

func _ready() -> void:
	if not is_instance_valid(anim_player) or not is_instance_valid(character_body):
		return
	
	anim_player.add_animation("Idle", preload("res://animations/idle.anim"))
	anim_player.add_animation("Running", preload("res://animations/running.anim"))
	anim_player.add_animation("Jumping", preload("res://animations/jumping.anim"))
	anim_player.add_animation("Sliding", preload("res://animations/sliding.anim"))
	anim_player.add_animation("Wallrunning", preload("res://animations/wallrunning.anim"))
	
	set_process(true)

func _process(delta: float) -> void:
	var velocity = character_body.velocity
	var is_jumping = character_body.is_on_floor() == false
	var is_sliding = velocity.length() > 0 and is_jumping
	var is_wallrunning = false # Placeholder for wallrunning detection logic
	
	var new_state: States = States.IDLE
	
	if is_wallrunning:
		new_state = States.WALLRUNNING
	elif is_sliding:
		new_state = States.SLIDING
	elif is_jumping:
		new_state = States.JUMPING
	elif velocity.length() > 0:
		new_state = States.RUNNING
	else:
		new_state = States.IDLE
	
	if current_state != new_state:
		switch_to_state(new_state)
	
	current_state = new_state

func switch_to_state(state: States) -> void:
	match state:
		States.IDLE:
			anim_player.play("Idle")
		States.RUNNING:
			anim_player.play("Running")
		States.JUMPING:
			anim_player.play("Jumping")
		States.SLIDING:
			anim_player.play("Sliding")
		States.WALLRUNNING:
			anim_player.play("Wallrunning")
