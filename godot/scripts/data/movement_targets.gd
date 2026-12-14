extends RefCounted
## Pure data: movement and gunplay target values from docs/kb/briefs/lore-movement-gunplay.md.
## Used by tests and the tuning pass as a reference. Never used by the game loop.

const BASE_SPRINT_TARGET: float = 10.0
const CHAIN_MAX_SPEED: float = 14.0
const CHAIN_WINDOW: float = 0.8
const CHAIN_STEP: float = 1.5
const WALL_RUN_MAX_TARGET: float = 12.0
const CLIMB_SPEED: float = 4.0
const CLIMB_MAX_TIME: float = 3.0
const CLIMB_REACH: float = 2.5
const FALL_SAFE_SPEED: float = 18.0
const FALL_LETHAL_SPEED: float = 30.0
const TTK_BODY_TARGET: float = 0.6
const TTK_HEAD_TARGET: float = 0.3
const HEADSHOT_MULT_TARGET: float = 2.0
const PLAYER_HEALTH: int = 100


static func as_dictionary() -> Dictionary:
	return {
		"BASE_SPRINT_TARGET": BASE_SPRINT_TARGET,
		"CHAIN_MAX_SPEED": CHAIN_MAX_SPEED,
		"CHAIN_WINDOW": CHAIN_WINDOW,
		"CHAIN_STEP": CHAIN_STEP,
		"WALL_RUN_MAX_TARGET": WALL_RUN_MAX_TARGET,
		"CLIMB_SPEED": CLIMB_SPEED,
		"CLIMB_MAX_TIME": CLIMB_MAX_TIME,
		"CLIMB_REACH": CLIMB_REACH,
		"FALL_SAFE_SPEED": FALL_SAFE_SPEED,
		"FALL_LETHAL_SPEED": FALL_LETHAL_SPEED,
		"TTK_BODY_TARGET": TTK_BODY_TARGET,
		"TTK_HEAD_TARGET": TTK_HEAD_TARGET,
		"HEADSHOT_MULT_TARGET": HEADSHOT_MULT_TARGET,
		"PLAYER_HEALTH": PLAYER_HEALTH,
	}
