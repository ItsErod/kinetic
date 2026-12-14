extends Node3D
## KINETIC entry point. The game is built from "part" scripts so each feature lives in its own file.
## Every path in PARTS that exists is instanced with new() and added as a child, in this order.
## Parts build their own nodes in code inside _ready().

const InputSetup = preload("res://scripts/input_setup.gd")

const PARTS := [
	"res://scripts/hub/hub_builder.gd",
	"res://scripts/hub/hub_dressing.gd",
	"res://scripts/hub/psx_props.gd",
	"res://scripts/weapons/range_targets.gd",
	"res://scripts/player/player.gd",
	"res://scripts/weapons/gun.gd",
	"res://scripts/ui/wrist_tablet.gd",
	"res://scripts/psx/psx_post.gd",
	"res://scripts/ui/scoreboard.gd",
	"res://scripts/debug_menu.gd",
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
	"res://scripts/ui/visor_hud.gd",
	"res://scripts/game/body_assembly.gd",
	"res://scripts/game/anim_lod.gd",
	"res://scripts/visual/quality_presets.gd",
	"res://scripts/game/spectator_cam.gd",
]


func _ready() -> void:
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
