extends RefCounted
## Pure helper for range challenge scoring.

static func final_time_ms(raw_ms: int, missed_targets: int, shots_fired: int, par_shots: int = 24, miss_penalty_ms: int = 1000, extra_shot_penalty_ms: int = 400) -> int:
	var total := raw_ms
	total += missed_targets * miss_penalty_ms
	var over := shots_fired - par_shots
	if over > 0:
		var blocks := over / 10
		if over % 10 > 0:
			blocks += 1
		total += blocks * extra_shot_penalty_ms
	return total


static func medal(final_ms: int, gold_ms: int, silver_ms: int, bronze_ms: int) -> String:
	if final_ms <= gold_ms:
		return "gold"
	if final_ms <= silver_ms:
		return "silver"
	if final_ms <= bronze_ms:
		return "bronze"
	return "none"


static func format_ms(ms: int) -> String:
	var total_ms := ms
	if total_ms < 0:
		total_ms = 0
	var minutes := total_ms / 60000
	var seconds := (total_ms % 60000) / 1000
	var millis := total_ms % 1000
	return "%02d:%02d.%03d" % [minutes, seconds, millis]


static func delta_text(final_ms: int, best_ms: int) -> String:
	if best_ms == 0 or final_ms < best_ms:
		return "NEW BEST"
	var diff_ms := final_ms - best_ms
	var sign := "+"
	if diff_ms < 0:
		sign = "-"
		diff_ms = -diff_ms
	var seconds := diff_ms / 1000.0
	return "%s%.3f s" % [sign, seconds]


static func load_best(path: String, key: String) -> int:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return 0
	if not cfg.has_section_key("range", key):
		return 0
	return int(cfg.get_value("range", key, 0))


static func save_best(path: String, key: String, ms: int) -> bool:
	var cfg := ConfigFile.new()
	cfg.load(path)
	var current := 0
	if cfg.has_section_key("range", key):
		current = int(cfg.get_value("range", key, 0))
	if current != 0 and ms >= current:
		return false
	cfg.set_value("range", key, ms)
	return cfg.save(path) == OK


static func self_test() -> bool:
	if final_time_ms(10000, 0, 24) != 10000:
		return false
	if final_time_ms(10000, 2, 24) != 12000:
		return false
	if final_time_ms(10000, 0, 34) != 10400:
		return false
	if final_time_ms(10000, 0, 35) != 10800:
		return false
	if medal(10000, 12000, 15000, 18000) != "gold":
		return false
	if medal(13000, 12000, 15000, 18000) != "silver":
		return false
	if medal(16000, 12000, 15000, 18000) != "bronze":
		return false
	if medal(19000, 12000, 15000, 18000) != "none":
		return false
	if format_ms(41230) != "00:41.230":
		return false
	if format_ms(0) != "00:00.000":
		return false
	if delta_text(10000, 0) != "NEW BEST":
		return false
	if delta_text(10000, 11250) != "-1.250 s":
		return false
	if delta_text(10400, 10000) != "+0.400 s":
		return false
	var tmp := "user://test_range.cfg"
	save_best(tmp, "best", 5000)
	if load_best(tmp, "best") != 5000:
		return false
	if save_best(tmp, "best", 6000):
		return false
	if load_best(tmp, "best") != 5000:
		return false
	save_best(tmp, "best", 4000)
	if load_best(tmp, "best") != 4000:
		return false
	if not DirAccess.remove_absolute(tmp):
		return false
	return true
