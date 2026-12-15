extends RefCounted
## Tuning numbers carried over from the frozen Bevy build (crates/kinetic-sim/src/sim.rs).
## Units are meters and seconds, Y is up. Use: const Tuning = preload("res://scripts/tuning.gd")

# Body
## Gravity constant in meters per second squared.
const GRAVITY := 32.0
## Standing height of the character in meters.
const STAND_HEIGHT := 1.7
## Crouching height of the character in meters.
const CROUCH_HEIGHT := 0.84
## Eye level when standing in meters.
const EYE_STAND := 1.6
## Eye level when sliding in meters.
const EYE_SLIDE := 0.62
## Radius of the character's body in meters.
const RADIUS := 0.35
## Mouse sensitivity for camera control.
const MOUSE_SENSITIVITY := 0.0022

# Ground and air
## Speed of sprinting in meters per second.
const SPRINT_SPEED := 9.4
## Speed of walking in meters per second.
const WALK_SPEED := 4.6
## Acceleration on ground in meters per second squared.
const GROUND_ACCEL := 85.0
## Friction on ground in meters per second squared.
const GROUND_FRICTION := 7.2
## Friction scale for bunny hop.
const BHOP_FRICTION_SCALE := 0.08
## Acceleration in air in meters per second squared.
const AIR_ACCEL := 2.2
## Jump speed in meters per second.
const JUMP_SPEED := 7.8
## Time buffer for jump input.
const JUMP_BUFFER := 0.1
## Time before losing jump ability after leaving ground.
const COYOTE_TIME := 0.1

# Wall run (Titanfall curve: hold altitude, then dip off)
## Minimum speed to start wall running.
const WALL_RUN_MIN_SPEED := 6.4
## Distance to detect a wall for wall running.
const WALL_RUN_DETECT := 0.85
## Hold time for wall running.
const WALL_RUN_HOLD := 0.62
## Maximum distance for wall running.
const WALL_RUN_MAX := 1.7
## Forward kick speed during wall kick.
const WALL_KICK_FORWARD := 9.5
## Outward kick speed during wall kick.
const WALL_KICK_OUT := 7.4
## Upward kick speed during wall kick.
const WALL_KICK_UP := 6.5
## Time to relatch onto a wall after kicking.
const WALL_RELATCH := 0.45
## Camera roll angle during wall running in degrees.
const WALL_RUN_CAMERA_ROLL_DEG := 12.0

# Slide
## Burst speed when entering slide.
const SLIDE_BURST := 5.8
## Friction during sliding.
const SLIDE_FRICTION := 1.15
## Acceleration on slope while sliding.
const SLIDE_SLOPE_ACCEL := 22.0
## Minimum speed to enter slide.
const SLIDE_MIN_ENTER := 6.2
## Minimum speed to keep sliding.
const SLIDE_MIN_KEEP := 3.4
## Maximum time for sliding.
const SLIDE_MAX_TIME := 1.7

# Mantle (default mode: auto vault low ledges, tap jump for high ledges)
## Height for low mantle.
const MANTLE_LOW := 1.15
## Height for high mantle.
const MANTLE_HIGH := 2.2
## Duration of mantle animation.
const MANTLE_DURATION := 0.36

# Carbine
## Rounds per minute for the gun.
const GUN_RPM := 720.0
## Damage per shot from the gun.
const GUN_DAMAGE := 25.0
## Range of the gun in meters.
const GUN_RANGE := 200.0
## Magnitude of the gun's magazine.
const GUN_MAG := 30
## Reload time for the gun in seconds.
const GUN_RELOAD := 1.8
## Pitch recoil angle in degrees.
const RECOIL_PITCH_DEG := 0.9
const RECOIL_YAW_DEG := 0.35
const RECOIL_RETURN := 9.0

# Range targets
const TARGET_HEALTH := 50.0
const TARGET_RESPAWN := 1.5

# Lighting constants for grim overcast day
const LIGHT_VOL_FOG_DENSITY := 0.014
const LIGHT_VOL_FOG_ALBEDO := Color(0.66, 0.63, 0.58)
const LIGHT_VOL_FOG_EMISSION := Color(0.015, 0.013, 0.010)
const LIGHT_FOG_LIGHT_COLOR := Color(0.58, 0.55, 0.50)
const LIGHT_FOG_DENSITY := 0.004
const LIGHT_GLOW_BLOOM := 0.03
const LIGHT_GLOW_HDR_THRESHOLD := 1.1
const LIGHT_GLOW_INTENSITY := 0.5
const LIGHT_AMBIENT_COLOR := Color(0.55, 0.56, 0.58)
const LIGHT_AMBIENT_ENERGY := 1.0
const LIGHT_FLOOR_ROUGHNESS := 0.7
const LIGHT_FLOOR_METALLIC := 0.0
const LIGHT_ACCENT_EMISSION := 0.0
const LIGHT_RAIN_AMOUNT_MULT := 0.0
const LIGHT_SPLASH_AMOUNT := 0

# Team and other constants (unchanged)
const TEAM_RED := Color(1.0, 0.25, 0.2)
const TEAM_BLUE := Color(0.25, 0.55, 1.0)
const NEON_EMISSION := Color(1.0, 1.0, 1.0)
const SKYLINE_COLOR := Color(0.8, 0.8, 0.8)
