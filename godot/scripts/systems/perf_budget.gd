extends RefCounted
## Pure helper: performance budget evaluator. No wiring needed, call static funcs.

const BUDGETS := {
	"min_spec": {"avg_ms": 11.1, "p95_ms": 16.7, "p99_ms": 25.0, "hitches_per_min": 3.0},
	"target": {"avg_ms": 5.5, "p95_ms": 8.3, "p99_ms": 12.0, "hitches_per_min": 1.0},
	"headless_logic": {"avg_ms": 4.0, "p95_ms": 8.0, "p99_ms": 16.0, "hitches_per_min": 6.0},
}

static func evaluate(report: Dictionary, budget_name: String = "target") -> Dictionary:
	var budget: Dictionary = BUDGETS.get(budget_name, BUDGETS["target"])
	var failures: Array = []
	var checks: int = 0
	var passed: int = 0

	if report.has("avg_ms"):
		checks += 1
		if float(report["avg_ms"]) > float(budget["avg_ms"]):
			failures.append("avg_ms %s > %s" % [_fmt(float(report["avg_ms"])), _fmt(float(budget["avg_ms"]))])
		else:
			passed += 1

	if report.has("p95_ms"):
		checks += 1
		if float(report["p95_ms"]) > float(budget["p95_ms"]):
			failures.append("p95_ms %s > %s" % [_fmt(float(report["p95_ms"])), _fmt(float(budget["p95_ms"]))])
		else:
			passed += 1

	if report.has("p99_ms"):
		checks += 1
		if float(report["p99_ms"]) > float(budget["p99_ms"]):
			failures.append("p99_ms %s > %s" % [_fmt(float(report["p99_ms"])), _fmt(float(budget["p99_ms"]))])
		else:
			passed += 1

	if report.has("hitches") and report.has("duration_s"):
		checks += 1
		var dur: float = maxf(float(report["duration_s"]), 0.001)
		var hpm: float = float(report["hitches"]) / dur * 60.0
		if hpm > float(budget["hitches_per_min"]):
			failures.append("hitches_per_min %s > %s" % [_fmt(hpm), _fmt(float(budget["hitches_per_min"]))])
		else:
			passed += 1

	var score: float = 0.0
	if checks > 0:
		score = float(passed) / float(checks) * 100.0
	var ok: bool = failures.is_empty() and checks > 0

	return {"ok": ok, "failures": failures, "score": score}

static func summarize(report: Dictionary) -> String:
	var avg: float = float(report.get("avg_ms", 0.0))
	var p95: float = float(report.get("p95_ms", 0.0))
	var p99: float = float(report.get("p99_ms", 0.0))
	var hitches: int = int(report.get("hitches", 0))
	var dur: float = float(report.get("duration_s", 1.0))
	var hpm: float = float(hitches) / maxf(dur, 0.001) * 60.0
	return "avg %s ms, p95 %s ms, p99 %s ms, %d hitches (%s/min)" % [
		_fmt(avg), _fmt(p95), _fmt(p99), hitches, _fmt(hpm)
	]

static func self_test() -> bool:
	# Test target budget with a passing report
	var good_report := {"avg_ms": 5.0, "p95_ms": 8.0, "p99_ms": 11.0, "hitches": 0, "duration_s": 60.0}
	var res: Dictionary = evaluate(good_report, "target")
	if not res["ok"] or res["score"] != 100.0:
		return false

	# Test target budget with a failing report
	var bad_report := {"avg_ms": 6.0, "p95_ms": 9.2, "p99_ms": 13.0, "hitches": 5, "duration_s": 60.0}
	res = evaluate(bad_report, "target")
	if res["ok"] or res["failures"].is_empty():
		return false
	if res["score"] < 0.0 or res["score"] > 100.0:
		return false

	# Test min_spec budget with a report that passes min but fails target
	var mid_report := {"avg_ms": 10.0, "p95_ms": 15.0, "p99_ms": 20.0, "hitches": 2, "duration_s": 60.0}
	res = evaluate(mid_report, "min_spec")
	if not res["ok"]:
		return false
	res = evaluate(mid_report, "target")
	if res["ok"]:
		return false

	# Test headless_logic budget
	var hl_report := {"avg_ms": 3.0, "p95_ms": 7.0, "p99_ms": 14.0, "hitches": 3, "duration_s": 60.0}
	res = evaluate(hl_report, "headless_logic")
	if not res["ok"]:
		return false

	# Test summarize returns a string
	var s: String = summarize(good_report)
	if s.is_empty():
		return false

	# Test unknown budget falls back to target
	res = evaluate(good_report, "nonexistent")
	if not res["ok"]:
		return false

	return true

static func _fmt(v: float) -> String:
	return "%.1f" % v
