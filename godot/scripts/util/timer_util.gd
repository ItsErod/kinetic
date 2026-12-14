extends RefCounted

class Cooldown extends RefCounted:
	var duration: float
	var remaining := 0.0

	func _init(d: float = 1.0):
		duration = d
		reset()

	func tick(delta: float) -> void:
		if remaining > 0.0:
			remaining -= delta

	func is_ready() -> bool:
		return remaining <= 0.0

	func trigger() -> bool:
		if is_ready():
			reset()
			return true
		return false

	func progress() -> float:
		return max(0.0, min(1.0, 1.0 - remaining / duration))

	func reset() -> void:
		remaining = duration

class Stopwatch extends RefCounted:
	var elapsed := 0.0
	var running := false

	func start() -> void:
		if not running:
			running = true

	func stop() -> void:
		if running:
			running = false

	func reset() -> void:
		elapsed = 0.0
		running = false

	func tick(delta: float) -> void:
		if running:
			elapsed += delta

static func frames_to_secs(frames: int, fps: float = 60.0) -> float:
	return frames / fps
