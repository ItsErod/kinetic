extends RefCounted
## Tuning numbers carried over from the frozen Bevy build (crates/kinetic-sim/src/sim.rs).
## Units are meters and seconds, Y is up. Use: const Tuning = preload("res://scripts/tuning.gd")

# Body
const GRAVITY := 32.0
const STAND_HEIGHT := 1.7
const CROUCH_HEIGHT := 0.84
const EYE_STAND := 1.6
const EYE_SLIDE := 0.62
const RADIUS := 0.35
const MOUSE_SENSITIVITY := 0.0022

# Ground and air
const SPRINT_SPEED := 9.4
const WALK_SPEED := 4.6
const GROUND_ACCEL := 85.0
const GROUND_FRICTION := 7.2
const BHOP_FRICTION_SCALE := 0.08
const AIR_ACCEL := 2.2
const JUMP_SPEED := 7.8
const JUMP_BUFFER := 0.1
const COYOTE_TIME := 0.1

# Wall run (Titanfall curve: hold altitude, then dip off)
const WALL_RUN_MIN_SPEED := 6.4
const WALL_RUN_DETECT := 0.85
const WALL_RUN_HOLD := 0.62
const WALL_RUN_MAX := 1.7
const WALL_KICK_FORWARD := 9.5
const WALL_KICK_OUT := 7.4
const WALL_KICK_UP := 6.5
const WALL_RELATCH := 0.45
const WALL_RUN_CAMERA_ROLL_DEG := 12.0

# Slide
const SLIDE_BURST := 5.8
const SLIDE_FRICTION := 1.15
const SLIDE_SLOPE_ACCEL := 22.0
const SLIDE_MIN_ENTER := 6.2
const SLIDE_MIN_KEEP := 3.4
const SLIDE_MAX_TIME := 1.7

# Mantle (default mode: auto vault low ledges, tap jump for high ledges)
const MANTLE_LOW := 1.15
const MANTLE_HIGH := 2.2
const MANTLE_DURATION := 0.36

# Carbine
const GUN_RPM := 720.0
const GUN_DAMAGE := 25.0
const GUN_RANGE := 200.0
const GUN_MAG := 30
const GUN_RELOAD := 1.8
const RECOIL_PITCH_DEG := 0.9
const RECOIL_YAW_DEG := 0.35
const RECOIL_RETURN := 9.0

# Range targets
const TARGET_HEALTH := 50.0
const TARGET_RESPAWN := 1.5
