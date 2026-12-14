extends Node
## First PARTS entry: establish the existing probe mouse guard before player _ready.
## Without a user argument there are no connections, input changes, writes or frames.

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--playtest="):
			preload("res://scripts/debug/quiet_mode.gd").force(true)
			preload("res://scripts/debug/quiet_mode.gd").apply_window()
			_start.call_deferred()
			return
	queue_free()


func _start() -> void:
	# --probe may also be supplied. Its tour disables the player and exits early.
	# Reuse its QuietMode guard, but remove the tour before the first rendered frame.
	var tour := get_parent().get_node_or_null("ProbeMode")
	if tour != null:
		if RenderingServer.frame_post_draw.is_connected(tour._on_first_draw):
			RenderingServer.frame_post_draw.disconnect(tour._on_first_draw)
		tour.set_process(false)
		tour.queue_free()
	var script = load("res://scripts/playtest/session.gd")
	if script == null or not script.can_instantiate():
		push_error("PLAYTEST: session could not load")
		get_tree().quit(2)
		return
	get_parent().add_child(script.new())
	queue_free()
