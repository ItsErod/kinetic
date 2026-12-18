extends Node3D

## RecoilTuning class for calculating weapon recoil based on fire rate and bullet spread.
## Exports variables for recoil strength, recovery speed, and spread angle.
## Provides signals for recoil start and end.

@export var recoil_strength: float = 10.0 ## Default recoil strength
## Holds the speed at which the recoil recovers.
@export var recovery_speed: float = 8.0 ## Default recovery speed
## Holds the angle of bullet spread during recoil.
@export var spread_angle: float = 2.0 ## Default spread angle in degrees

## Emitted when the recoil effect starts.
signal recoil_started
## Emitted when the recoil effect ends.
signal recoil_ended

## Stores the current amount of applied recoil.
var current_recoil: float = 0.0
## Indicates whether the weapon is currently recoiling.
var is_recoiling: bool = false

func _ready() -> void:
	pass

## Method to apply recoil effect when a shot is fired
func apply_recoil(fire_rate: float) -> void:
	if not is_recoiling:
		is_recoiling = true
		emit_signal("recoil_started")
	
	current_recoil += recoil_strength * fire_rate
	
	# Apply recoil transformation to the node
	rotation_degrees.y -= current_recoil
	
	# Schedule recovery if recoil has been applied
	call_deferred("_recover_from_recoil")

## Private method to handle recoil recovery
func _recover_from_recoil() -> void:
	if is_recoiling:
		current_recoil -= recovery_speed
		
		if current_recoil <= 0.0:
			current_recoil = 0.0
			is_recoiling = false
			emit_signal("recoil_ended")
		
		# Continue recovering until fully recovered
		call_deferred("_recover_from_recoil")
		rotation_degrees.y += current_recoil

## Method to reset recoil state (e.g., when player reloads or changes weapon)
func reset_recoil() -> void:
	if is_recoiling:
		is_recoiling = false
		current_recoil = 0.0
		rotation_degrees.y = 0.0
		emit_signal("recoil_ended")
