## Character class that handles vaulting mechanics.
extends CharacterBody3D

## Duration of the vault animation in seconds.
@export var vault_duration: float = 0.5
## Height reached during the vault.
@export var vault_height: float = 2.0
## Speed at which the character moves during the vault.
@export var vault_speed: float = 10.0

## Indicates if the character is currently vaulting.
var is_vaulting: bool = false
## Starting position of the vault.
var vault_start_position: Vector3
## Ending position of the vault.
var vault_end_position: Vector3
## Timer used to manage the duration of the vault.
var vault_timer: Timer

## Initializes the vault timer and connects its timeout signal.
func _ready() -> void:
	vault_timer = Timer.new()
	vault_timer.one_shot = true
	vault_timer.timeout.connect(_on_vault_timeout)
	add_child(vault_timer)

func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("vault") and not is_vaulting:
		start_vault()

## Starts the vaulting process when triggered.
func start_vault() -> void:
	is_vaulting = true
	vault_start_position = global_transform.origin
	vault_end_position = vault_start_position + transform.basis.z * vault_speed * vault_duration
	vault_timer.start(vault_duration)

## Handles the end of the vault animation.
func _on_vault_timeout() -> void:
	is_vaulting = false
	global_transform.origin = vault_end_position
