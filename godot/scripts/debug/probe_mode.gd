## This script handles applying render presets and running look audits based on command-line arguments.
extends Node3D

## Holds the reference to the node responsible for rendering presets.
@onready var render_preset_node = get_tree().get_first_node_in_group("render_preset")
## Holds the reference to the node responsible for look auditing.
@onready var look_audit_node = get_tree().get_first_node_in_group("look_audit")

## Called when the node enters the scene tree; processes command-line arguments.
func _ready() -> void:
	var args = OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--render-preset="):
			var preset_name = arg.split("=")[1]
			call_deferred("_apply_render_preset", preset_name)
			return

## Applies a specified render preset if the corresponding node is available.
func _apply_render_preset(preset_name: String) -> void:
	if render_preset_node != null and render_preset_node.has_method("apply"):
		render_preset_node.apply(preset_name)
		print("PROBE_PRESET " + preset_name + " applied")
	else:
		print("PROBE_PRESET " + preset_name + " missing applier")

	if look_audit_node != null and look_audit_node.has_method("run_deferred"):
		look_audit_node.run_deferred()
