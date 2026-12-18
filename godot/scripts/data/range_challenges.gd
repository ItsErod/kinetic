## Data file: load as a static utility, no node required.
extends RefCounted

const CHALLENGES: Dictionary = {
	"warmup": {
		"id": "warmup",
		"title": "Warmup",
		"description": "8 targets, easy pace to settle in.",
		"target_count": 8,
		"target_health": 50,
		"up_time": 6.0,
		"gold_ms": 12000,
		"silver_ms": 18000,
		"bronze_ms": 26000,
		"layout": [
			Vector3(0.0, 0.0, -15.0),
			Vector3(3.0, 0.0, -20.0),
			Vector3(-3.0, 0.0, -25.0),
			Vector3(0.0, 0.0, -30.0),
			Vector3(4.0, 0.0, -35.0),
			Vector3(-4.0, 0.0, -40.0),
			Vector3(0.0, 0.0, -45.0),
			Vector3(2.0, 0.0, -50.0),
		],
	},
	"carbine_12": {
		"id": "carbine_12",
		"title": "Carbine 12",
		"description": "12 targets, the default time attack.",
		"target_count": 12,
		"target_health": 50,
		"up_time": 5.0,
		"gold_ms": 15000,
		"silver_ms": 22000,
		"bronze_ms": 32000,
		"layout": [
			Vector3(0.0, 0.0, -12.0),
			Vector3(5.0, 0.0, -16.0),
			Vector3(-5.0, 0.0, -20.0),
			Vector3(0.0, 0.0, -24.0),
			Vector3(6.0, 0.0, -28.0),
			Vector3(-6.0, 0.0, -32.0),
			Vector3(0.0, 0.0, -36.0),
			Vector3(4.0, 0.0, -40.0),
			Vector3(-4.0, 0.0, -44.0),
			Vector3(0.0, 0.0, -48.0),
			Vector3(5.0, 0.0, -52.0),
			Vector3(-5.0, 0.0, -56.0),
		],
	},
	"strafe_run": {
		"id": "strafe_run",
		"title": "Strafe Run",
		"description": "10 targets while moving along the lanes.",
		"target_count": 10,
		"target_health": 50,
		"up_time": 4.0,
		"gold_ms": 18000,
		"silver_ms": 26000,
		"bronze_ms": 38000,
		"layout": [
			Vector3(-10.0, 0.0, -15.0),
			Vector3(-6.0, 0.0, -20.0),
			Vector3(-2.0, 0.0, -25.0),
			Vector3(2.0, 0.0, -30.0),
			Vector3(6.0, 0.0, -35.0),
			Vector3(10.0, 0.0, -40.0),
			Vector3(6.0, 0.0, -45.0),
			Vector3(2.0, 0.0, -50.0),
			Vector3(-2.0, 0.0, -55.0),
			Vector3(-6.0, 0.0, -60.0),
		],
	},
	"headshots": {
		"id": "headshots",
		"title": "Headshots",
		"description": "8 small targets, head only counts.",
		"target_count": 8,
		"target_health": 50,
		"up_time": 3.0,
		"gold_ms": 14000,
		"silver_ms": 20000,
		"bronze_ms": 30000,
		"layout": [
			Vector3(0.0, 0.0, -18.0),
			Vector3(8.0, 0.0, -24.0),
			Vector3(-8.0, 0.0, -30.0),
			Vector3(0.0, 0.0, -36.0),
			Vector3(10.0, 0.0, -42.0),
			Vector3(-10.0, 0.0, -48.0),
			Vector3(0.0, 0.0, -54.0),
			Vector3(6.0, 0.0, -60.0),
		],
	},
	"long_range": {
		"id": "long_range",
		"title": "Long Range",
		"description": "6 targets at 40 to 80 m.",
		"target_count": 6,
		"target_health": 50,
		"up_time": 8.0,
		"gold_ms": 20000,
		"silver_ms": 30000,
		"bronze_ms": 45000,
		"layout": [
			Vector3(0.0, 0.0, -40.0),
			Vector3(5.0, 0.0, -50.0),
			Vector3(-5.0, 0.0, -60.0),
			Vector3(0.0, 0.0, -70.0),
			Vector3(8.0, 0.0, -75.0),
			Vector3(-8.0, 0.0, -80.0),
		],
	},
}


static func get_challenge(id: String) -> Dictionary:
	if CHALLENGES.has(id):
		return CHALLENGES[id]
	return {}


static func all_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for key in CHALLENGES:
		ids.append(key)
	return ids


static func get_layout(id: String, seed: int = 0) -> Array:
	var ch := get_challenge(id)
	if ch.is_empty():
		return []
	var base: Array = ch.get("layout", [])
	var out: Array = base.duplicate()
	if out.size() <= 1:
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = out[i]
		out[i] = out[j]
		out[j] = tmp
	return out


static func self_test() -> bool:
	var ids := all_ids()
	if ids.size() != 5:
		return false
	for id in ids:
		var ch := get_challenge(id)
		if ch.is_empty():
			return false
		if not ch.has("id") or not ch.has("title") or not ch.has("description"):
			return false
		if not ch.has("target_count") or not ch.has("target_health"):
			return false
		if not ch.has("up_time") or not ch.has("gold_ms"):
			return false
		if not ch.has("silver_ms") or not ch.has("bronze_ms"):
			return false
		if not ch.has("layout"):
			return false
		var layout: Array = ch["layout"]
		if layout.size() != int(ch["target_count"]):
			return false
		for pos in layout:
			if not (pos is Vector3):
				return false
			if pos.z > -10.0 or pos.z < -90.0:
				return false
			if pos.x < -12.0 or pos.x > 12.0:
				return false
			if pos.y != 0.0:
				return false
		if int(ch["target_health"]) != 50:
			return false
		if ch["gold_ms"] >= ch["silver_ms"] or ch["silver_ms"] >= ch["bronze_ms"]:
			return false
	var l1 := get_layout("carbine_12", 123)
	var l2 := get_layout("carbine_12", 123)
	if l1.size() != 12 or l2.size() != 12:
		return false
	for i in range(l1.size()):
		if l1[i] != l2[i]:
			return false
	var l3 := get_layout("carbine_12", 456)
	var same := true
	for i in range(l1.size()):
		if l1[i] == l3[i]:
			same = false
			break
	if same:
		return false
	return true
