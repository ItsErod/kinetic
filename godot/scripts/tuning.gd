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

# Wallrun feel (Mirror's Edge style: latch at speed, gentle hold, then dip off; kick chains wall to wall)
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
const WALLRUN_MAX_ENTRY_ANGLE_DEG := 70.0  # max angle between velocity and the wall plane to latch
const WALLRUN_ENTRY_BOOST := 0.6  # m/s added to the projected speed on latch
const WALLRUN_SPEED_DECAY := 0.7  # m/s lost per second along the wall
const WALLRUN_MIN_RUN_SPEED := 4.0  # decay never takes the run below this
const WALLRUN_STICK := 1.5  # m/s pushed into the wall to stay attached
const WALLRUN_HOLD_VY := 0.0  # vertical speed the run eases toward during the hold
const WALLRUN_VERTICAL_EASE := 7.0  # 1/s, how fast vertical speed eases to the hold
const WALLRUN_DIP_GRAVITY_SCALE := 0.35  # gravity fraction after WALL_RUN_HOLD
const WALLRUN_RAY_HEIGHT := 1.0  # detection ray height above the feet
const WALLRUN_ROLL_IN_TIME := 0.12  # seconds to ease the camera roll in
const WALLRUN_ROLL_OUT_TIME := 0.2  # seconds to ease the camera roll out
const WALLRUN_FOV_KICK := 3.0  # degrees of extra fov while running
const WALL_KICK_LOOK_BLEND := 0.25  # max blend of the kick direction toward the look direction
const WALL_KICK_MIN_OUT_DOT := 0.25  # kick direction always leaves the wall at least this much
const WALLRUN_DROP_PUSH := 1.0  # m/s away from the wall when letting go
const WALLRUN_LETGO_DOT := 0.5  # steering away from the wall past this lets go
const WALLRUN_SAME_WALL_NORMAL_DOT := 0.7  # same collider with a normal this close counts as the same wall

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

# Vault (sprint over waist high obstacles with jump; mantle speed carry polish)
const VAULT_MIN_SPEED := 5.0          # forward speed needed to vault (m/s)
const VAULT_MIN_HEIGHT := 0.5         # lowest obstacle top above the feet (m)
const VAULT_MAX_HEIGHT := 1.15        # highest obstacle top above the feet (m)
const VAULT_TIME := 0.3               # base time to clear the obstacle (s)
const VAULT_TIME_MAX := 0.45          # longest a vault may take for wide obstacles (s)
const VAULT_SPEED_KEEP := 0.8         # fraction of entry speed kept on exit
const VAULT_KNEE_HEIGHT := 0.4        # height of the obstacle probe ray (m)
const VAULT_REACH := 1.3              # how far ahead the knee ray looks (m)
const VAULT_MAX_DEPTH := 1.4          # deepest obstacle that still counts as a vault (m)
const VAULT_DEPTH_STEP := 0.15        # step of the depth scan over the top (m)
const VAULT_CLEARANCE := 0.12         # feet clearance over the obstacle top (m)
const VAULT_LAND_MARGIN := 0.15       # extra space past the far edge, on top of the radius (m)
const VAULT_MAX_STEP_UP := 0.3        # landing floor may be at most this much higher (m)
const VAULT_MAX_LIFT := 1.6           # cap on the arc lift solve (m)
const VAULT_FORWARD_DOT := 0.5        # wish and velocity must point this much forward
const VAULT_DIP_FALL_SPEED := 9.0     # fake fall speed fed to the land dip at the top
const VAULT_CAM_TILT := 4.0           # forward camera tilt at the top (degrees)
const MANTLE_EXIT_SPEED_KEEP := 0.5   # fraction of entry speed kept after a moving mantle
const MANTLE_SPEED_MIN := 5.0         # entry speed that counts as a moving mantle (m/s)
const MANTLE_CAM_TILT := 6.0          # forward camera tilt during a moving mantle (degrees)

# Carbine
const GUN_RPM := 800.0
const GUN_DAMAGE := 25.0
## Range of the gun in meters.
const GUN_RANGE := 200.0
## Magnitude of the gun's magazine.
const GUN_MAG := 30
const GUN_RELOAD := 2.0  # tactical reload (rounds left in the mag)
const RECOIL_PITCH_DEG := 0.9
const RECOIL_YAW_DEG := 0.35
const RECOIL_RETURN := 9.0

# Range targets
const TARGET_HEALTH := 50.0
const TARGET_RESPAWN := 1.5

# Lighting (rainy neon dusk pass)
const LIGHT_VOL_FOG_DENSITY := 0.02
const LIGHT_VOL_FOG_ALBEDO := Color(0.60, 0.62, 0.64)
const LIGHT_VOL_FOG_EMISSION := Color(0.004, 0.004, 0.005)
const LIGHT_FOG_LIGHT_COLOR := Color(0.50, 0.53, 0.56)
const LIGHT_FOG_DENSITY := 0.012
const LIGHT_GLOW_BLOOM := 0.03
const LIGHT_GLOW_HDR_THRESHOLD := 1.1
const LIGHT_GLOW_INTENSITY := 0.5
const LIGHT_SSR_MAX_STEPS := 64
const LIGHT_AMBIENT_COLOR := Color(0.46, 0.48, 0.52)
const LIGHT_AMBIENT_ENERGY := 0.75
const LIGHT_FLOOR_ROUGHNESS := 0.7
const LIGHT_FLOOR_METALLIC := 0.0
const LIGHT_FLOOR_Y := -0.5
const LIGHT_FLOOR_Y_TOLERANCE := 0.3
const LIGHT_TEAM_X := 24.0
const LIGHT_TEAM_OMNI_ENERGY := 3.0
const LIGHT_TEAM_OMNI_RANGE := 12.0
const LIGHT_TEAM_OMNI_HEIGHT := 4.5
const LIGHT_NEON_EMISSION := 5.0
const LIGHT_ACCENT_EMISSION := 0.0
const LIGHT_RAIN_AMOUNT_MULT := 0.0
const LIGHT_SPLASH_AMOUNT := 0
const LIGHT_SPLASH_RADIUS := 8.0
const LIGHT_SPLASH_LIFETIME := 0.25

# Feel (movement feel pass)
const SLIDE_HOP_BOOST := 1.2
const SLIDE_HOP_MAX_SPEED := 14.0
const WALL_JUMP_GRACE := 0.12
const LAND_DIP_MIN_SPEED := 3.0
const LAND_DIP_SCALE := 0.012
const LAND_DIP_MAX := 0.22
const LAND_DIP_RETURN := 14.0
const EYE_LERP_RATE := 10.0
const CAMERA_ROLL_RATE := 10.0
const BASE_FOV := 95.0
const SPRINT_FOV_KICK := 8.0
const FOV_SMOOTH := 6.0

# Carbine feel
# Recoil pattern per shot index, in degrees: x = yaw (positive kicks right), y = pitch (positive kicks up).
const RECOIL_PATTERN := [
	Vector2(0.0, 1.1), Vector2(0.05, 1.05), Vector2(-0.05, 1.0), Vector2(0.1, 0.95),
	Vector2(0.2, 0.85), Vector2(0.3, 0.75), Vector2(0.35, 0.65), Vector2(0.25, 0.55),
	Vector2(-0.1, 0.5), Vector2(-0.3, 0.5), Vector2(-0.4, 0.45), Vector2(-0.3, 0.45),
	Vector2(0.1, 0.4), Vector2(0.3, 0.4), Vector2(0.35, 0.4), Vector2(0.1, 0.4),
]
const RECOIL_PATTERN_LOOP_FROM := 8
const RECOIL_RESET_TIME := 0.3
const RECOIL_JITTER_DEG := 0.05
const VIEW_KICK_STIFFNESS := 300.0
const VIEW_KICK_DAMPING := 25.0
const VIEW_KICK_BACK := 1.2
const VIEW_KICK_SIDE := 0.2
const VIEW_KICK_PITCH := 2.0
const VIEW_SWAY_SCALE := 0.6
const VIEW_SWAY_MAX := 0.04
const VIEW_SWAY_RETURN := 8.0
const ADS_FOV_MULT := 0.8
const ADS_RECOIL_MULT := 0.55
const ADS_SPEED := 14.0
const ADS_VIEW_POS := Vector3(0.0, -0.115, -0.36)
const ADS_SWAY_MULT := 0.3
const MUZZLE_FLASH_COLOR := Color(1.0, 0.55, 0.15)
const MUZZLE_FLASH_ENERGY := 6.0
const MUZZLE_FLASH_RANGE := 5.0
const MUZZLE_FLASH_TIME := 0.045
const MUZZLE_QUAD_SIZE := 0.14
const MUZZLE_QUAD_EMISSION := 8.0
const TRACER_COLOR := Color(1.0, 0.75, 0.35)
const TRACER_WIDTH := 0.012
const TRACER_EMISSION := 6.0
const TRACER_FADE := 0.05
const DECAL_POOL_SIZE := 32
const DECAL_SIZE := 0.11
const DECAL_OFFSET := 0.006
const DECAL_COLOR := Color(0.03, 0.03, 0.03, 0.9)
const SPARK_AMOUNT := 14
const SPARK_LIFETIME := 0.25
const SPARK_SPEED_MIN := 3.0
const SPARK_SPEED_MAX := 7.0
const SPARK_SPREAD_DEG := 40.0
const SPARK_GRAVITY := 12.0
const SPARK_SIZE := 0.02
const SPARK_EMISSION := 6.0
const SPARK_COLOR := Color(1.0, 0.8, 0.3)
const RELOAD_DIP := Vector3(0.02, -0.12, 0.04)
const RELOAD_TILT_DEG := Vector3(-18.0, 10.0, 32.0)
const RELOAD_MAG_DROP := 0.25
const RELOAD_PHASE_DOWN := 0.2
const RELOAD_PHASE_MAG_OUT := 0.25
const RELOAD_PHASE_MAG_IN := 0.3
const SPARK_CLEANUP_MARGIN := 0.3

# Carbine M4 (feel pass 2: snappy, controllable, a little kick). weapon_profiles.gd "carbine" wins when present.
const GUN_RELOAD_EMPTY := 2.5          # empty reload, ends with a bolt release (s)
const GUN_BOLT_RELEASE_AT := 0.85      # fraction of the empty reload where the bolt slams home
const GUN_BOLT_KICK := 0.6             # viewmodel kick velocity on bolt release
const GUN_HEADSHOT_MULT := 2.0
const ADS_TIME := 0.16                 # seconds from hip to full ADS
const HIP_SPREAD_DEG := 1.2            # hip cone (degrees, full angle radius) before bloom
const ADS_SPREAD_DEG := 0.1            # ADS cone (degrees)
const HIP_BLOOM_PER_SHOT_DEG := 0.35   # bloom added per shot
const HIP_BLOOM_MAX_DEG := 3.0         # bloom cap
const HIP_BLOOM_RECOVER := 0.25        # seconds for bloom to fall back to zero after the last shot
const FIRST_SHOT_IDLE := 0.3           # idle time after which the next shot has no spread (s)
const SHOT_FOV_PUNCH_DEG := 0.6        # camera fov punch per shot (degrees)
const SHOT_FOV_RETURN := 0.08          # seconds for the punch to return
const VIEW_KICK_UP := 0.15             # small upward viewmodel kick velocity per shot
const GUN_LOW_AMMO := 8                # ammo_low fires once when the mag reaches this
const GUN_SPRINT_POSE_SPEED := 5.5     # horizontal speed (m/s) above which the sprint pose blends in
const GUN_SPRINT_POSE_POS := Vector3(-0.05, -0.07, 0.04)
const GUN_SPRINT_POSE_ROT_DEG := Vector3(-12.0, 28.0, 14.0)
const GUN_SPRINT_POSE_RATE := 10.0     # 1/s blend rate in and out of the sprint pose
const GUN_LAND_DIP_SCALE := 0.006      # viewmodel dip (m) per m/s of landing impact
const GUN_LAND_DIP_MAX := 0.06
const GUN_LAND_DIP_STIFFNESS := 160.0  # spring back after a landing dip
const GUN_LAND_DIP_DAMPING := 16.0

# Anim state (player anim contract read by the animation system and bots)
const ANIM_SPRINT_MIN_SPEED := 5.5
const ANIM_FIRING_WINDOW := 0.12
const ANIM_AIM_THRESHOLD := 0.5

# Player body (render layers are 1-based layer numbers, as in the editor)
const BODY_LAYER_WORLD := 1
const BODY_LAYER_FIRST_PERSON := 19
const BODY_LAYER_THIRD_PERSON := 20
const BODY_DEBUG_CAM_BACK := 3.0
const BODY_DEBUG_CAM_UP := 0.4

# Course (parkour practice course, scripts/hub/parkour_course.gd). Local space: the run goes along +Z,
# X is across (east is +X). Origin picked from hub_builder.gd: x 45..59, z -14..54 is free floor.
const COURSE_ORIGIN := Vector3(52.0, 0.0, -14.0)
const COURSE_FALLBACK_ORIGIN := Vector3(0.0, 0.0, 60.0)
const COURSE_HALF_WIDTH := 7.0
const COURSE_START_PAD := 6.0
const COURSE_START_PAD_H := 0.1
const COURSE_WALLRUN_Z := 9.0
const COURSE_WALLRUN_LEN := 8.0
const COURSE_WALLRUN_H := 5.0
const COURSE_WALLRUN_THICK := 0.5
const COURSE_WALLRUN_HALF_GAP := 5.5
const COURSE_VAULT_Z := 21.0
const COURSE_VAULT_H := 0.9
const COURSE_VAULT_DEPTH := 0.8
const COURSE_VAULT_WIDTH := 8.0
const COURSE_VAULT_SPACING := 5.0
const COURSE_VAULT_COUNT := 3
const COURSE_MANTLE_Z := 35.0
const COURSE_MANTLE_LOW_H := 1.8
const COURSE_MANTLE_HIGH_H := 2.6
const COURSE_MANTLE_DEPTH := 2.0
const COURSE_MANTLE_HIGH_DEPTH := 2.5
const COURSE_MANTLE_WIDTH := 6.0
const COURSE_SLOPE_LEN := 5.0
const COURSE_TUNNEL_LEN := 7.0
const COURSE_TUNNEL_CEIL := 1.1
const COURSE_TUNNEL_WIDTH := 3.0
const COURSE_TAKEOFF_RAMP := 4.0
const COURSE_TAKEOFF_DECK := 2.0
const COURSE_DECK_H := 1.0
const COURSE_GAP := 4.0
const COURSE_LANDING := 6.0
const COURSE_EDGE_STRIP := 0.08
const COURSE_EDGE_GLOW := 4.0
const COURSE_ARROW_GLOW := 3.0
const COURSE_LABEL_H := 4.5
const COURSE_SAVE_PATH := "user://course.cfg"

# Range challenge (time attack, scored on fastest final time; lower is better)
const RANGE_GOLD_MS := 15000     # final time at or under this earns gold
const RANGE_SILVER_MS := 19000   # final time at or under this earns silver
const RANGE_BRONZE_MS := 25000   # final time at or under this earns bronze
const RANGE_TARGET_COUNT := 12   # pop-ups in the fixed sequence
const RANGE_PAIR_COUNT := 4      # the last this many pop two at a time
const RANGE_TARGET_UP := 3.0     # seconds a pop-up stays before it retracts
const RANGE_MISS_PENALTY_MS := 1000  # per retracted target
const RANGE_PAR_SHOTS := 24          # shots allowed before the shot penalty starts
const RANGE_SHOT_BLOCK := 10         # shots per penalty block over par (partial blocks count)
const RANGE_SHOT_PENALTY_MS := 400   # per block of shots over par

# Player health
const PLAYER_MAX_HEALTH := 100.0
const PLAYER_MAX_ARMOR := 0.0           # starting armor (absorbs part of each hit while it lasts)
const PLAYER_ARMOR_ABSORB := 0.6        # share of a hit the armor soaks
const PLAYER_REGEN_DELAY := 5.0         # seconds after the last hit before regen starts
const PLAYER_REGEN_RATE := 25.0         # health per second while regenerating
const PLAYER_FALL_DAMAGE_SPEED := 22.0  # impact speed (m/s) below which a landing is free
const PLAYER_FALL_DAMAGE_PER_MS := 8.0  # damage per m/s of impact speed over the threshold
const PLAYER_DEATH_FRICTION := 6.0      # horizontal slow down (m/s^2 scale) while dead on the floor
const PLAYER_DEATH_TILT_TIME := 0.6     # seconds for the camera to tip to the floor
const PLAYER_DEATH_TILT_PITCH := -75.0  # degrees of head pitch when down
const PLAYER_DEATH_TILT_ROLL := 35.0    # degrees of camera roll when down
const PLAYER_DEATH_EYE := 0.35          # eye height when down
const RESPAWN_DELAY := 3.0              # seconds dead before respawning

# Bot nav (waypoint graph, scripts/bots/)
const BOT_NAV_SPACING := 2.5            # grid spacing of floor samples (m)
const BOT_NAV_SPACING_HEADLESS := 5.0   # coarser grid when running headless (smoke, server)
const BOT_NAV_HALF_EXTENT := 59.0       # half size of the sampled square around the hub origin (m)
const BOT_NAV_RAY_TOP := 20.0           # height the floor rays start from (m)
const BOT_NAV_RAY_BOTTOM := -2.0        # lowest floor the rays accept (m)
const BOT_NAV_CLEARANCE := 1.8          # free capsule height needed above a waypoint (m)
const BOT_NAV_CLEAR_RADIUS := 0.35      # radius of that capsule (m)
const BOT_NAV_MIN_NORMAL_Y := 0.7       # surfaces steeper than this are not floor
const BOT_NAV_LEDGE_MIN := 0.45         # surface this far above the ground floor counts as a ledge
const BOT_NAV_MAX_POINTS := 1500        # hard cap on waypoints
const BOT_NAV_LINK_DIST := 4.0          # walk and mantle links up to this horizontal distance (m)
const BOT_NAV_STEP_HEIGHT := 0.45       # walk links allow at most this height difference (m)
const BOT_NAV_JUMP_DIST := 5.0          # flat gap jumps up to this horizontal distance (m)
const BOT_NAV_CHEST_HEIGHT := 1.2       # height of the line of sight ray between waypoints (m)
const BOT_NAV_GAP_DEPTH := 1.0          # no floor within this depth under the midpoint means a gap (m)
const BOT_NAV_MANTLE_COST := 2.0        # A star weight multiplier for mantle links
const BOT_NAV_JUMP_COST := 1.5          # A star weight multiplier for jump links
const BOT_NAV_ROWS_PER_FRAME := 6       # grid rows sampled per physics frame
const BOT_NAV_LINK_NODES_PER_FRAME := 60  # waypoints linked per physics frame

# Bot skill (scripts/bots/bot_brain.gd). Difficulty runs 0 (easy) to 1 (hard); each pair is easy..hard.
const BOT_SKILL_DEFAULT := 0.5          # difficulty used when the bot has none set
const BOT_SKILL_SPREAD := 0.15          # random +- spread around the default per bot
const BOT_REACTION_EASY := 0.6          # seconds an enemy must be seen before the first shot
const BOT_REACTION_HARD := 0.2
const BOT_AIM_ERROR_EASY := 4.0         # aim cone half angle (degrees)
const BOT_AIM_ERROR_HARD := 0.8
const BOT_BURST_EASY := Vector2i(2, 4)  # shots per burst (min, max)
const BOT_BURST_HARD := Vector2i(4, 7)
const BOT_BURST_PAUSE_EASY := 0.7       # seconds between bursts
const BOT_BURST_PAUSE_HARD := 0.3
const BOT_STRAFE_PERIOD_EASY := 1.8     # seconds between strafe direction changes
const BOT_STRAFE_PERIOD_HARD := 0.6
const BOT_DAMAGE_EASY := 0.6            # multiplier on GUN_DAMAGE
const BOT_DAMAGE_HARD := 1.0
const BOT_RPM_FACTOR := 0.8             # bots fire at GUN_RPM times this
const BOT_FOV_DEG := 110.0
const BOT_VIEW_RANGE := 60.0
const BOT_MEMORY_TIME := 4.0            # seconds a last seen position is remembered
const BOT_ENGAGE_MIN := 8.0             # preferred engage distance band (m)
const BOT_ENGAGE_MAX := 25.0
const BOT_COVER_HEALTH := 0.35          # health ratio under which the bot looks for cover
const BOT_COVER_RADIUS := 25.0          # waypoints this close are cover candidates (m)
const BOT_COVER_HOLD := 3.0             # seconds to stay in cover once there
const BOT_COVER_COOLDOWN := 8.0         # seconds before cover can be sought again

# Bot match (scripts/bots/bot_manager.gd)
const BOT_MATCH_PER_TEAM := 5           # team size including the player
const BOT_MATCH_DIFFICULTY := 0.5       # 0 easy .. 1 hard
const BOT_RESPAWN_DELAY := 3.0          # seconds a dead bot waits before respawning
const BOT_SPAWN_SIDE_X := 30.0          # fallback spawn: red at -X, blue at +X (m from the player spawn)
const BOT_SPAWN_SPREAD := 2.5           # fallback spawn: spacing between bots on a side (m)
const BOT_SPAWN_JITTER := 1.5           # random offset around a chosen spawn point (m)

# Skyline (scripts/hub/skyline_backdrop.gd): dusk sky, distant city ring, haze. No real lights.
const SKYLINE_SEED := 7741                       # fixed seed so the skyline is the same every run
const SKYLINE_CENTER := Vector3(0, 0, 0)         # hub centre the ring wraps around
const SKYLINE_SKY_TOP := Color(0.07, 0.03, 0.16)        # deep purple overhead
const SKYLINE_SKY_HORIZON := Color(0.95, 0.42, 0.16)    # orange band low on the horizon
const SKYLINE_SKY_CURVE := 0.06                  # small = orange stays hugged to the horizon
const SKYLINE_SKY_ENERGY := 1.0
const SKYLINE_GROUND_HORIZON := Color(0.32, 0.10, 0.22) # purple below the horizon line
const SKYLINE_GROUND_BOTTOM := Color(0.02, 0.015, 0.04)
const SKYLINE_GROUND_CURVE := 0.04
const SKYLINE_CLOUD_TINT := Color(0.42, 0.20, 0.32, 0.85) # sky_cover_modulate (alpha = cloud strength)
const SKYLINE_CLOUD_TEX_SIZE := Vector2i(512, 256)
const SKYLINE_CLOUD_FREQ := 0.012                # noise frequency for the cloud cover
const SKYLINE_SUN_ANGLE_MAX := 6.0               # deg, keeps the sun disk tiny behind the clouds
const SKYLINE_BUILDING_COUNT := 52               # 40 to 60
const SKYLINE_RADIUS_MIN := 120.0                # m from the hub centre
const SKYLINE_RADIUS_MAX := 260.0
const SKYLINE_HEIGHT_MIN := 30.0                 # m
const SKYLINE_HEIGHT_MAX := 160.0
const SKYLINE_HEIGHT_POWER := 1.8                # >1 = mostly shorter towers, a few tall ones
const SKYLINE_WIDTH_MIN := 10.0                  # m footprint side
const SKYLINE_WIDTH_MAX := 28.0
const SKYLINE_BUILDING_COLOR := Color(0.035, 0.03, 0.05)
const SKYLINE_BASE_Y := -2.0                     # sink the bases a little below the floor
const SKYLINE_WINDOW_SIDE_CHANCE := 0.45         # chance a tower also gets a lit side face
const SKYLINE_WINDOW_CELL := Vector2(3.0, 3.6)   # m per window cell (x, y)
const SKYLINE_WINDOW_LIT_MIN := 0.18             # fraction of windows lit per face
const SKYLINE_WINDOW_LIT_MAX := 0.5
const SKYLINE_WINDOW_ENERGY := 2.2
const SKYLINE_WINDOW_WARM := Color(1.0, 0.68, 0.34)     # most windows
const SKYLINE_WINDOW_COOL := Color(0.75, 0.85, 1.0)     # some office white
const SKYLINE_WINDOW_COOL_CHANCE := 0.2
const SKYLINE_WINDOW_ACCENT_CHANCE := 0.08       # chance a face is cyan or magenta instead
const SKYLINE_SIDE_TINT_AMOUNT := 0.25           # red tint toward west (-X), blue toward east (+X)
const SKYLINE_RED := Color(1.0, 0.12, 0.08)
const SKYLINE_BLUE := Color(0.12, 0.35, 1.0)
const SKYLINE_CYAN := Color(0.1, 0.9, 1.0)
const SKYLINE_MAGENTA := Color(1.0, 0.12, 0.8)
const SKYLINE_WARNING_COLOR := Color(1.0, 0.05, 0.03)
const SKYLINE_WARNING_MIN_HEIGHT := 90.0         # only towers this tall get warning lights
const SKYLINE_WARNING_SIZE := 0.9                # m
const SKYLINE_WARNING_ENERGY := 6.0
const SKYLINE_WARNING_RATE := 0.6                # blinks per second
const SKYLINE_WARNING_DUTY := 0.35               # fraction of each cycle the light is on
const SKYLINE_BILLBOARD_COUNT := 10
const SKYLINE_BILLBOARD_SIZE := Vector2(14.0, 6.0)      # m, scaled 0.7..1.3 per board
const SKYLINE_BILLBOARD_ENERGY := 2.6
const SKYLINE_BILLBOARD_FLICKER := 0.12          # 0..1 brightness wobble
const SKYLINE_CROWN_CHANCE := 0.35               # chance of a red/blue roof strip on a tower
const SKYLINE_CROWN_HEIGHT := 0.8                # m
const SKYLINE_CROWN_ENERGY := 2.0
const SKYLINE_HAZE_COUNT := 8
const SKYLINE_HAZE_RADIUS := 100.0               # m, between the hub walls and the skyline
const SKYLINE_HAZE_SIZE := Vector2(140.0, 45.0)
const SKYLINE_HAZE_Y := 14.0
const SKYLINE_HAZE_COLOR := Color(0.45, 0.24, 0.42, 0.22)

# --- Zipline ---
const ZIP_ATTACH_RADIUS := 1.1        # m from the hands to the cable to grab it
const ZIP_MIN_ATTACH_SPEED := 3.0     # m/s needed for a jump grab (interact grabs at any speed)
const ZIP_REATTACH_COOLDOWN := 0.5    # s after a dismount before any cable can be grabbed again
const ZIP_HANG_OFFSET := 1.65         # m from the cable down to the player origin (feet)
const ZIP_BASE_SPEED := 9.0           # m/s minimum ride speed on attach
const ZIP_ACCEL := 6.0                # m/s per second gained downhill, lost uphill
const ZIP_MAX_SPEED := 22.0
const ZIP_SAG_PER_M := 0.03           # cable sag in metres per metre of span
const ZIP_JUMP_UP := 5.5
const ZIP_JUMP_FORWARD_BOOST := 3.0
const ZIP_END_POP := 3.0
const ZIP_SPREAD_MULT := 1.6
const ZIP_FOV_KICK := 6.0
const ZIP_WHINE_PITCH_MIN := 0.8
const ZIP_WHINE_PITCH_MAX := 1.6
const ZIP_MIN_RIDE_SPEED := 4.5       # uphill never slows below this, so every line rides both ways
const ZIP_SLOPE_FULL := 0.08          # cable grade (rise over run) that gives the full ZIP_ACCEL
const ZIP_SNAP_TIME := 0.12           # s to ease from the grab point onto the hang point

# Jump pads (props/jump_pad.gd, hub/hub_jump_pads.gd)
const JUMP_PAD_COOLDOWN := 0.6  # s before the same body can be launched by the same pad again
const JUMP_PAD_KEEP_H := 0.55  # fraction of the body's horizontal speed kept on launch
# Apex = v^2 / (2 * GRAVITY). At GRAVITY 32, 13.5 m/s only reaches ~2.85 m, so the ~7.5 m apex
# the design asks for needs sqrt(2 * 32 * 7.5) = ~21.9 m/s.
const JUMP_PAD_UP_SPEED := 21.9
const JUMP_PAD_FWD_SPEED := 9.0
const JUMP_PAD_FOV_KICK := 8.0  # degrees
const JUMP_PAD_SHAKE := 0.15  # trauma
const JUMP_PAD_PULSE_HZ := 1.5

# Breakable glass panes (scripts/props/glass_pane.gd)
const GLASS_CRASH_MIN_SPEED := 9.0  # m/s horizontal needed to crash through a pane
const GLASS_CRASH_SPEED_KEEP := 0.95  # velocity multiplier after a crash
const GLASS_SHARD_COUNT := 14
const GLASS_SHARD_IMPULSE := 3.5
const GLASS_SHARD_LIFETIME := 3.0  # seconds
const GLASS_RESPAWN_TIME := 20.0  # seconds

# Data shards (props/data_shard.gd, hub/hub_data_shards.gd, ui/shard_counter.gd)
const SHARD_COUNT_TARGET := 12
const SHARD_SPIN_DEG_PER_S := 90.0
const SHARD_BOB_AMPLITUDE := 0.15
const SHARD_BOB_HZ := 0.6
const SHARD_TRIGGER_RADIUS := 0.7
const SHARD_LIGHT_RANGE := 2.5
const SHARD_LIGHT_ENERGY := 0.8
const SHARD_POP_TIME := 0.25
const SHARD_LORE_SHOW_TIME := 3.5
const SHARD_COUNTER_IDLE_ALPHA := 0.35
const SHARD_EMISSION := Color(0.3, 0.95, 1.0)
const SHARD_GOLD := Color(1.0, 0.82, 0.3)

# Updraft fans (props/updraft_fan.gd, hub/hub_updraft_fans.gd)
# Lift per frame is (GRAVITY + UPDRAFT_ACCEL) * strength, so the column cancels gravity at full strength
# and pushes up by UPDRAFT_ACCEL; with the top falloff, bodies settle and hover about 60% up the column.
const UPDRAFT_ACCEL := 32.0  # m/s^2 upward at the base
const UPDRAFT_MAX_RISE_SPEED := 9.0
const UPDRAFT_TOP_FALLOFF := 0.15  # strength multiplier at the column top
const UPDRAFT_FALL_DAMP := 0.85  # per-physics-frame multiplier on downward velocity
const UPDRAFT_AIR_CONTROL_MULT := 1.4
const UPDRAFT_DEFAULT_HEIGHT := 9.0
const UPDRAFT_DEFAULT_RADIUS := 1.3
const UPDRAFT_BLADE_SPIN_RPS := 6.0
const UPDRAFT_ENTER_SHAKE := 0.12
const UPDRAFT_FOV_KICK := 4.0
const UPDRAFT_COLUMN_ALPHA := 0.08
const UPDRAFT_SCROLL_SPEED := 1.6

# Crumbling platforms (props/crumble_platform.gd, hub/hub_crumble_platforms.gd)
const CRUMBLE_DELAY := 0.65  # seconds from first contact to collapse
const CRUMBLE_RESPAWN := 4.0  # seconds gone before rebuilding
const CRUMBLE_SHAKE_AMP := 0.04  # metres of tile jitter at the end of the delay
const CRUMBLE_FALL_DIST := 6.0
const CRUMBLE_FALL_TIME := 0.9
const CRUMBLE_REBUILD_TIME := 0.35
const CRUMBLE_DEBRIS_COUNT := 5

# Boost rings (props/boost_ring.gd, hub/hub_boost_rings.gd)
const RING_RADIUS := 1.6
const RING_TRIGGER_DEPTH := 0.5
const RING_BOOST := 6.0  # m/s added along the pass direction
const RING_BOOST_MIN_EXIT := 12.0
const RING_LATERAL_KEEP := 0.6
const RING_UP_NUDGE := 1.5
const RING_REARM := 0.6
const RING_SPIN_DEG_S := 45.0
const RING_FLASH_TIME := 0.25
const RING_SHAKE := 0.15
const RING_CHAIN_WINDOW := 2.5
const RING_CHAIN_BONUS := 1.5
const RING_CHAIN_BONUS_MAX := 4.5
const RING_CHAIN_PITCH_STEP := 0.12
