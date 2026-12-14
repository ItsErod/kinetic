extends SceneTree
## Headless self test for scripts/tablet/page_stats.gd.
## Run: godot --headless --path godot -s res://tests/duet/test_page_stats.gd (exits 0 on pass).

const PageStats = preload("res://scripts/tablet/page_stats.gd")
const StatsTracker = preload("res://scripts/save/stats_tracker.gd")
const ProfileStore = preload("res://scripts/save/profile_store.gd")
const TEST_PATH := "user://duet_test_page_stats.json"

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func _row(page: PageStats, label: String) -> String:
	for r in page.stat_rows():
		if r[0] == label:
			return str(r[1])
	return "?"


func _run() -> void:
	await process_frame
	# Alone: everything reads zero and nothing breaks.
	var lone: PageStats = PageStats.new()
	root.add_child(lone)
	check(lone.is_in_group("tablet_pages"), "joins group tablet_pages")
	check(_row(lone, "KILLS") == "0", "no tracker gives zero kills")
	check(lone.sorted_times().is_empty(), "no times")
	check(lone._time_labels[0].text == "NO RUNS YET", "empty times text")
	lone.free()

	check(PageStats.format_time(83456) == "1:23.456", "format_time, got " + PageStats.format_time(83456))
	check(PageStats.format_time(5) == "0:00.005", "format_time small")
	check(PageStats.format_time(-1) == "--:--.---", "format_time negative")

	var store: ProfileStore = ProfileStore.new()
	store.path = TEST_PATH
	store.load_on_ready = false
	root.add_child(store)
	store.set_section("range_times", {"lane_a": 61000, "lane_b": 45000, "junk": "x", "zero": 0})
	var tracker: StatsTracker = StatsTracker.new()
	tracker.save_on_match_end = false
	root.add_child(tracker)
	tracker.add("kills", 6)
	tracker.add("deaths", 4)
	tracker.add("shots_fired", 10)
	tracker.add("shots_hit", 5)

	var events := Node.new()
	events.add_user_signal("run_finished")
	events.add_to_group("game_events")
	root.add_child(events)

	var page: PageStats = PageStats.new()
	root.add_child(page)
	check(_row(page, "KILLS") == "6", "lifetime kills, got " + _row(page, "KILLS"))
	check(_row(page, "K/D") == "1.50", "k/d, got " + _row(page, "K/D"))
	check(_row(page, "ACCURACY") == "50%", "accuracy, got " + _row(page, "ACCURACY"))
	check(page.sorted_times() == [["lane_a", 61000], ["lane_b", 45000]], "times from profile, got %s" % str(page.sorted_times()))

	events.emit_signal("run_finished", null, "lane_a", 59000)
	events.emit_signal("run_finished", null, "lane_c", 70000)
	events.emit_signal("run_finished", null, "lane_b", 50000)
	check(page.best_times() == {"lane_a": 59000, "lane_b": 45000, "lane_c": 70000}, "session runs merge, got %s" % str(page.best_times()))
	events.emit_signal("run_finished", 42000)
	check(int(page.best_times().get("range", 0)) == 42000, "one argument form counts as course range")
	check(page._time_labels[0].text == "LANE_A" and page._time_values[0].text == "0:59.000", "first row text, got " + page._time_labels[0].text + " " + page._time_values[0].text)

	tracker.add("kills", 1)
	check(page._stat_names[0].text == "KILLS" and page._stat_labels[0].text == "7", "stats_changed refreshes, got " + page._stat_labels[0].text)

	page.handle_action("down")
	check(page.times_scroll == 0, "four courses fit without scrolling")
	for k in PageStats.VISIBLE_TIMES:
		page._on_run_finished(null, "extra_%02d" % k, 90000 + k)
	page.handle_action("down")
	check(page.times_scroll == 1, "scrolls once the list is longer than the view")
	for k in 20:
		page.handle_action("down")
	check(page.times_scroll == page.sorted_times().size() - PageStats.VISIBLE_TIMES, "scroll ceiling")
	for k in 20:
		page.handle_action("up")
	check(page.times_scroll == 0, "scroll floor")
	page.handle_action("left")
	check(not page.show_lifetime, "toggle to match view")
	check(not page.handle_action("jump"), "unknown action")
	check(not page.handle_action("back"), "back is left to the host")

	# Tablet page contract: fills the 1280 x 800 viewport, mouse hover and mode tabs work.
	var holder := Control.new()
	holder.size = Vector2(1280, 800)
	root.add_child(holder)
	var big: PageStats = PageStats.new()
	holder.add_child(big)
	await process_frame
	await process_frame
	check(big.fills_viewport, "fills_viewport is true")
	check(big.size.is_equal_approx(Vector2(1280, 800)), "page fills the tablet viewport, got " + str(big.size))
	var last: Rect2 = big._time_rows[0].get_global_rect()
	check(last.end.y <= 800.0 and last.size.y >= 40.0, "time rows fit at a readable size")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	big._tabs[1].gui_input.emit(click)
	check(not big.show_lifetime, "clicking THIS MATCH switches the mode")
	big._tabs[0].gui_input.emit(click)
	check(big.show_lifetime, "clicking LIFETIME switches back")
	big._time_rows[0].mouse_entered.emit()
	check(big.hovered_time == 0, "hovering a time row selects it")
	holder.queue_free()

	page.queue_free()
	tracker.queue_free()
	store.queue_free()
	events.queue_free()
	if failures == 0:
		print("TEST OK test_page_stats")
	quit(0 if failures == 0 else 1)
