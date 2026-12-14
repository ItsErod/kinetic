extends SceneTree
## Headless self test for scripts/match/team_score_banner.gd (with scripts/game/mode_tdm.gd as the source).
## Run: godot --headless --path godot -s res://tests/duet/test_team_score_banner.gd (exits 0 on pass).

const Banner = preload("res://scripts/match/team_score_banner.gd")
const ModeTdm = preload("res://scripts/game/mode_tdm.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	check(Banner.format_clock(75.4) == "1:16", "format_clock rounds up, got " + Banner.format_clock(75.4))
	check(Banner.format_clock(600.0) == "10:00", "format_clock ten minutes")
	check(Banner.format_clock(0.0) == "0:00", "format_clock zero")
	check(Banner.format_clock(-1.0) == "--:--", "format_clock no clock")

	var banner: Banner = Banner.new()
	root.add_child(banner)
	check(banner.is_in_group("team_score_banner"), "joins group team_score_banner")
	check(not banner.visible, "hidden before a match")
	check(banner.clock_text() == "--:--", "no clock yet")

	var player := Node3D.new()
	player.add_to_group("player")
	player.set_meta("team", "blue")
	root.add_child(player)

	# mode_tdm added after the banner is picked up through node_added.
	var mode: ModeTdm = ModeTdm.new()
	mode.use_internal_clock = false
	mode.score_limit = 3
	mode.time_limit = 90.0
	root.add_child(mode)
	await process_frame
	mode.start_match()
	check(banner.visible, "shown when the match starts")
	check(banner.clock_text() == "1:30", "clock from time_limit, got " + banner.clock_text())
	check(banner.score_text("red") == "0" and banner.score_text("blue") == "0", "scores reset")
	check((banner._you["blue"] as Label).visible and not (banner._you["red"] as Label).visible, "local team marked")
	check((banner._bars["red"] as ProgressBar).max_value == 3.0, "bar max is the score limit")

	mode.add_score("red", 1)
	mode.add_score("blue", 1)
	mode.add_score("blue", 1)
	check(banner.score_text("red") == "1" and banner.score_text("blue") == "2", "scores follow score_changed")
	mode.set_time_left(20.0)
	check(banner.clock_text() == "0:20", "clock follows time_left_changed")
	check((banner._clock as Label).get_theme_color("font_color") == Banner.WARN, "low time turns amber")
	mode.add_score("blue", 1)
	check(banner.result_text == "BASTION WINS", "win line, got " + banner.result_text)

	# Draw on time.
	mode.start_match()
	check(banner.result_text == "", "new match clears the result")
	mode.time_up()
	check(banner.result_text == "DRAW", "draw line")
	banner.result_seconds = 0.1
	banner.show_result("red")
	check(banner.result_text == "KESTREL WINS", "manual result")
	for i in 30:
		banner._process(0.01)
	check(banner.result_text == "", "result clears after result_seconds")

	# Fallback clock from a match_timer while no mode_tdm is running.
	var timer := Node.new()
	timer.add_user_signal("tick")
	timer.add_to_group("match_timer")
	root.add_child(timer)
	await process_frame
	timer.emit_signal("tick", 45)
	check(banner.clock_text() == "0:45", "match_timer drives the clock when mode_tdm is not running")
	mode.start_match()
	timer.emit_signal("tick", 5)
	check(banner.clock_text() == "1:30", "running mode_tdm wins over match_timer")

	banner.queue_free()
	mode.queue_free()
	player.queue_free()
	timer.queue_free()
	if failures == 0:
		print("TEST OK test_team_score_banner")
	quit(0 if failures == 0 else 1)
