extends CharacterBody3D

@export var vault_duration: float = 0.5
@export var vault_height: float = 2.0
@export var vault_speed: float = 10.0

var is_vaulting: bool = false
var vault_start_position: Vector3
var vault_end_position: Vector3
var vault_timer: Timer

func _ready() -> void:
	vault_timer = Timer.new()
	vault_timer.one_shot = true
	vault_timer.timeout.connect(_on_vault_timeout)
	add_child(vault_timer)

func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("vault") and not is_vaulting:
		start_vault()

func start_vault() -> void:
	is_vaulting = true
	vault_start_position = global_transform.origin
	vault_end_position = vault_start_position + transform.basis.z * vault_speed * vault_duration
	vault_timer.start(vault_duration)

func _on_vault_timeout() -> void:
	is_vaulting = false
	global_transform.origin = vault_end_position
