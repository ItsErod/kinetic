## Autoload or static helper: Bot callsigns for red (Kestrel Tactical) and blue (Bastion Security).
extends RefCounted


const RED: Array[String] = [
	"Ironside", "Vandal", "Hex", "Ledger", "Rook", "Cinder", "Fang", "Grit",
	"Jinx", "Kilo", "Lash", "Mako", "Nyx", "Onyx", "Pike", "Quill",
	"Raze", "Sable", "Talon", "Umbra", "Vex", "Wraith", "Xeno", "Yard",
	"Zephyr", "Blitz", "Cobra", "Drift", "Ember", "Flint", "Gale", "Havoc",
	"Ivy", "Jolt", "Krait", "Lynx", "Mist", "Nadir", "Ox", "Pulse",
]

const BLUE: Array[String] = [
	"Bulwark", "Sentry", "Anchor", "Rampart", "Bastion", "Garrison", "Warden", "Citadel",
	"Rampart2", "Bastion2", "Garrison2", "Warden2", "Sentry2", "Anchor2", "Bulwark2", "Rampart3",
	"Bastion3", "Garrison3", "Warden3", "Sentry3", "Anchor3", "Bulwark3", "Rampart4", "Bastion4",
	"Garrison4", "Warden4", "Sentry4", "Anchor4", "Bulwark4", "Rampart5", "Bastion5", "Garrison5",
	"Warden5", "Sentry5", "Anchor5", "Bulwark5", "Rampart6", "Bastion6",
]


static func pick(team: String, seed: int) -> String:
	var list: Array[String] = _list_for(team)
	if list.is_empty():
		return "Unit"
	var idx: int = absi(seed) % list.size()
	return list[idx]


static func pick_many(team: String, count: int, seed: int = 0) -> PackedStringArray:
	var list: Array[String] = _list_for(team)
	var out := PackedStringArray()
	if list.is_empty() or count <= 0:
		return out
	var n: int = mini(count, list.size())
	var start: int = absi(seed) % list.size()
	for i in range(n):
		var idx: int = (start + i) % list.size()
		out.append(list[idx])
	return out


static func squad_tag(team: String) -> String:
	if team == "red":
		return "KST"
	return "BST"


static func self_test() -> bool:
	var seen := {}
	for name in RED:
		if name.is_empty():
			return false
		if seen.has(name):
			return false
		seen[name] = true
	for name in BLUE:
		if name.is_empty():
			return false
		if seen.has(name):
			return false
		seen[name] = true
	return true


static func _list_for(team: String) -> Array[String]:
	if team == "red":
		return RED
	return BLUE
