extends RefCounted
## KINETIC Duet animation tuning, part two: body assembly (D32), ledge hang (D33) and animation LOD (D34).
## Split out of game/anim_tuning.gd (Dec 14 2026) under the contested files rule, because anim_tuning.gd is on the
## PC edit lane (inbox M162 hold). Owner: Claude Duet. Constants only, safe to preload anywhere:
##   const DuetAnimTuning = preload("res://scripts/game/duet_anim_tuning.gd")

# --- Body assembly (D32 body_assembly.gd) ---
## Seconds: assemble (wire outline fills to solid), disassemble, bot spawn in, and the two halves of a loadout swap.
const ASSEMBLY_TIME := 1.5
const DISASSEMBLY_TIME := 1.0
const ASSEMBLY_SPAWN_TIME := 1.2
const ASSEMBLY_SWAP_OUT := 0.4
const ASSEMBLY_SWAP_IN := 0.6
## Wire lines per metre, their width as a fraction of a cell, the bright band at the fill line (metres) and the glow.
const ASSEMBLY_WIRE_DENSITY := 18.0
const ASSEMBLY_WIRE_WIDTH := 0.06
const ASSEMBLY_BAND := 0.04
const ASSEMBLY_GLOW := 3.0
## Pale steel white, not cyan (rule 10, no neon). The team light stays the only saturated colour.
const ASSEMBLY_COLOR := Color(0.82, 0.84, 0.86)
## Play the D15 nanobot particles alongside (particles only, the material does the reveal).
const ASSEMBLY_PARTICLES := true

# --- Ledge hang layer (D33 anim_ledge.gd) ---
## Hands on the ledge in skeleton space (origin at the feet, facing -Z): height, half spread and distance ahead.
const LEDGE_HAND_Y := 1.88
const LEDGE_HAND_SPREAD := 0.24
const LEDGE_HAND_Z := -0.22
## Hanging swing: hips pitch (degrees) and its period (seconds).
const LEDGE_SWING_DEG := 4.0
const LEDGE_SWING_PERIOD := 2.4
## Shimmy: metres per hand over hand cycle, cycles per second at full ledge_dir, hand lift, hips sway (degrees).
const LEDGE_SHIMMY_STEP := 0.3
const LEDGE_SHIMMY_RATE := 1.6
const LEDGE_SHIMMY_LIFT := 0.06
const LEDGE_SHIMMY_SWAY_DEG := 5.0
## Pull up: hips rise and move toward the wall by ledge_pull; knees come up past LEDGE_PULL_KNEES.
const LEDGE_PULL_RISE := 0.6
const LEDGE_PULL_FORWARD := 0.18
const LEDGE_PULL_KNEES := 0.5
const LEDGE_PULL_KNEE_DEG := 70.0
## Seconds for the hang to blend in, and for the drop (letting go) to blend out.
const LEDGE_BLEND_IN := 0.12
const LEDGE_DROP_TIME := 0.25
## One handed shooting: the right hand leaves the ledge and points here (skeleton space, added to the pull rise).
const LEDGE_AIM_TARGET := Vector3(0.12, 1.5, -0.7)

# --- Animation level of detail (D34 anim_lod.gd) ---
## Distances (metres from the player camera) at full LOD scale: full rate with IK inside LOD_NEAR, half rate without
## IK up to LOD_FAR, a quarter rate and the plain clip pose (no procedural layers) beyond.
const LOD_NEAR := 15.0
const LOD_FAR := 40.0
const LOD_MID_DIVISOR := 2
const LOD_FAR_DIVISOR := 4
## Soldiers outside the camera view update at this rate (Hz).
const LOD_HIDDEN_HZ := 5.0
## Frame budget for all soldier animation updates (ms), the frames averaged, and how the distances shrink when over
## budget (times LOD_SCALE_STEP per check, down to LOD_SCALE_MIN) and grow back when under 70 percent of it.
const LOD_BUDGET_MS := 1.5
const LOD_COST_WINDOW := 30
const LOD_SCALE_STEP := 0.9
const LOD_SCALE_MIN := 0.4
