## Autoload or static-only data module for the 240 fps perf budget on the RTX 5080.
class_name PerfTargets
extends RefCounted

const TOTAL_MS: float = 4.17
const AVG_FPS_MIN: int = 240
const LOW1_FPS_MIN: int = 144

const SLICES: Dictionary = {
	"fog": 0.5,
	"reflections": 0.6,
	"bloom": 0.2,
	"lights": 0.8,
	"scripts": 0.7,
	"rest": 1.3,
}


static func total_ms() -> float:
	return TOTAL_MS


static func slice_ms(name: String) -> float:
	if SLICES.has(name):
		return float(SLICES[name])
	return -1.0


static func check(avg_ms: float, low1_fps: float) -> Dictionary:
	var avg_ok: bool = avg_ms <= TOTAL_MS
	var low1_ok: bool = low1_fps >= float(LOW1_FPS_MIN)
	var headroom_ms: float = TOTAL_MS - avg_ms
	return {
		"avg_ok": avg_ok,
		"low1_ok": low1_ok,
		"headroom_ms": headroom_ms,
	}
