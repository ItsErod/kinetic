## A utility class for managing cooldowns and a stopwatch.
extends RefCounted

## Represents a cooldown timer with a fixed duration.
class Cooldown extends RefCounted:
	## Holds the total duration of the cooldown in seconds.
	var duration: float
	## Stores the remaining time until the cooldown is ready.
	var remaining := 0.0

	## Initializes the cooldown with a given duration and resets it.
	func _init(d: float = 1.0):
		duration = d
		reset()

	## Reduces the remaining time by the elapsed delta time each frame.
	func tick(delta: float) -> void:
		if remaining > 0.0:
			remaining -= delta

	## Checks if the cooldown has completed and is ready to trigger.
	func is_ready() -> bool:
		return remaining <= 0.0

	## Resets the cooldown if it's ready and returns whether it triggered.
	func trigger() -> bool:
		if is_ready():
			reset()
			return true
		return false

	## Calculates the progress of the cooldown as a percentage.
	func progress() -> float:
		return max(0.0, min(1.0, 1.0 - remaining / duration))

	## Resets the cooldown to its full duration.
	func reset() -> void:
		remaining = duration

## Represents a simple stopwatch that can be started, stopped, and reset.
class Stopwatch extends RefCounted:
	## Tracks the elapsed time since the stopwatch was started.
	var elapsed := 0.0
	## Indicates whether the stopwatch is currently running.
	var running := false

	## Starts the stopwatch if it's not already running.
	func start() -> void:
		if not running:
			running = true

	## Stops the stopwatch if it's currently running.
	func stop() -> void:
		if running:
			running = false

	## Resets the stopwatch to zero time and stops it.
	func reset() -> void:
		elapsed = 0.0
		running = false

	## Updates the elapsed time while the stopwatch is running.
	func tick(delta: float) -> void:
		if running:
			elapsed += delta

## Converts a number of frames into seconds based on the FPS.
static func frames_to_secs(frames: int, fps: float = 60.0) -> float:
	return frames / fps
