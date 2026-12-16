extends Node3D
## KINETIC entry point. The game is built from "part" scripts so each feature lives in its own file.
## Every path in PARTS that exists is instanced with new() and added as a child, in this order.
## Parts build their own nodes in code inside _ready().

const InputSetup = preload("res://scripts/input_setup.gd")

## Array of paths to scripts that represent different parts of the game.
const PARTS := [
	"res://scripts/hub/hub_builder.gd",
	"res://scripts/hub/lighting_pass.gd",
	"res://scripts/visual/overcast_sun_rig.gd",
	"res://scripts/visual/area_lights.gd",
	"res://scripts/visual/volumetric_fog_zones.gd",
	"res://scripts/visual/light_shafts.gd",
	"res://scripts/visual/ambient_dust.gd",
	"res://scripts/visual/reflection_rig.gd",
	"res://scripts/hub/hub_columns.gd",
	"res://scripts/hub/hub_catwalks.gd",
	"res://scripts/hub/hub_pipes_trays.gd",
	"res://scripts/hub/hub_doorways.gd",
	"res://scripts/hub/hub_cover_props.gd",
	"res://scripts/visual/material_pass.gd",
	"res://scripts/visual/decal_scatter.gd",
	"res://scripts/visual/decal_grime.gd",
	"res://scripts/visual/puddle_decals.gd",
	"res://scripts/visual/facility_stencils.gd",
	"res://scripts/hub/poster_wall.gd",
	"res://scripts/hub/stencil_decal.gd",
	"res://scripts/visual/gi_rig.gd",
	"res://scripts/hub/hub_dressing.gd",
	"res://scripts/hub/hub_rooms.gd",
	"res://scripts/world/ridge_silhouette.gd",
	"res://scripts/hub/parkour_course.gd",
	"res://scripts/hub/hub_ziplines.gd",
	"res://scripts/weapons/range_targets.gd",
	"res://scripts/player/player.gd",
	"res://scripts/audio/hit_feedback_sfx.gd",
	"res://scripts/weapons/gun.gd",
	"res://scripts/ui/wrist_tablet.gd",
	"res://scripts/ui/scoreboard.gd",
	"res://scripts/debug_menu.gd",
	"res://scripts/match/match_state.gd",
	"res://scripts/game/match_timer.gd",
	"res://scripts/ui/hud.gd",
	"res://scripts/ui/pause_settings.gd",
	"res://scripts/audio/sfx.gd",
	"res://scripts/game/range_challenge.gd",
	"res://scripts/ui/boot_screen.gd",
	"res://scripts/debug/probe_mode.gd",
	"res://scripts/game/fp_body.gd",
	"res://scripts/game/viewmodel_arms.gd",
	"res://scripts/game/soldier_factory.gd",
	"res://scripts/game/anim_debug_viewer.gd",
	"res://scripts/game/tablet_arm.gd",
	"res://scripts/game/fp_shading.gd",
	"res://scripts/game/viewmodel_camera.gd",
	"res://scripts/game/soldier_shading.gd",
	"res://scripts/game/anim_reactions.gd",
	"res://scripts/game/anim_events.gd",
	"res://scripts/tablet/tablet_messages_feed.gd",
	"res://scripts/bots/waypoint_builder.gd",
	"res://scripts/bots/bot_manager.gd",
	"res://scripts/match/tdm_match_flow.gd",
	"res://scripts/audio/ui_sounds.gd",
	"res://scripts/ui/version_tag.gd",
	"res://scripts/ui/whats_new_popup.gd",
	"res://scripts/ui/test_checklist.gd",
	"res://scripts/ui/controls_overlay.gd",
	"res://scripts/debug/perf_overlay.gd",
	"res://scripts/debug/feedback_capture.gd",
	"res://scripts/debug/frame_stats.gd",
	"res://scripts/debug/recording_hotkeys.gd",
	"res://scripts/debug/movement_trail.gd",
	"res://scripts/ui/feedback_toast.gd",
	"res://scripts/ui/frame_graph.gd",
	"res://scripts/hub/hub_glass_panes.gd",
	"res://scripts/debug/replay_mode.gd",
	"res://scripts/fx/red_team_emissive_material.gd",
	"res://scripts/hub/room_dressing.gd",
]


## Initializes the game by setting up input and loading game components.
func _ready() -> void:
	preload("res://scripts/debug/quiet_mode.gd").apply_window()
	InputSetup.ensure()
	for path in PARTS:
		if not ResourceLoader.exists(path):
			continue
		var script = load(path)
		if script == null:
			push_error("KINETIC: failed to load part " + path)
			continue
		var node = script.new()
		node.name = path.get_file().get_basename().to_pascal_case()
		add_child(node)
	print("KINETIC main ready, parts: ", get_child_count())
