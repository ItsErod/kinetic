extends RefCounted
## Pure data for map 01 (team deathmatch). Wire as a static data source; call the static funcs from map builders.

const RED := "red"
const BLUE := "blue"

static func rooms() -> Array:
	return [
		{"id": "west_hall", "centre": Vector3(-14.0, 0.0, 0.0), "size": Vector3(10.0, 5.0, 12.0), "kind": "hall"},
		{"id": "west_lobby", "centre": Vector3(-22.0, 0.0, 0.0), "size": Vector3(8.0, 5.0, 10.0), "kind": "lobby"},
		{"id": "mid_core", "centre": Vector3(0.0, 0.0, 0.0), "size": Vector3(12.0, 6.0, 14.0), "kind": "core"},
		{"id": "north_atrium", "centre": Vector3(0.0, 0.0, 12.0), "size": Vector3(10.0, 5.0, 8.0), "kind": "atrium"},
		{"id": "south_atrium", "centre": Vector3(0.0, 0.0, -12.0), "size": Vector3(10.0, 5.0, 8.0), "kind": "atrium"},
		{"id": "east_hall", "centre": Vector3(14.0, 0.0, 0.0), "size": Vector3(10.0, 5.0, 12.0), "kind": "hall"},
		{"id": "east_lobby", "centre": Vector3(22.0, 0.0, 0.0), "size": Vector3(8.0, 5.0, 10.0), "kind": "lobby"},
		{"id": "vault", "centre": Vector3(0.0, 0.0, 20.0), "size": Vector3(8.0, 4.0, 8.0), "kind": "vault"},
	]


static func corridors() -> Array:
	return [
		{"from": "west_lobby", "to": "west_hall", "width": 3.0, "height": 4.0},
		{"from": "west_hall", "to": "mid_core", "width": 3.0, "height": 4.0},
		{"from": "mid_core", "to": "east_hall", "width": 3.0, "height": 4.0},
		{"from": "east_hall", "to": "east_lobby", "width": 3.0, "height": 4.0},
		{"from": "mid_core", "to": "north_atrium", "width": 2.5, "height": 4.0},
		{"from": "mid_core", "to": "south_atrium", "width": 2.5, "height": 4.0},
		{"from": "north_atrium", "to": "vault", "width": 2.0, "height": 3.5},
	]


static func spawns(team: String) -> Array:
	var out: Array = []
	if team == RED:
		out = [
			Vector3(-22.0, 0.0, -3.0),
			Vector3(-22.0, 0.0, 0.0),
			Vector3(-22.0, 0.0, 3.0),
			Vector3(-20.0, 0.0, -3.0),
			Vector3(-20.0, 0.0, 3.0),
		]
	elif team == BLUE:
		out = [
			Vector3(22.0, 0.0, -3.0),
			Vector3(22.0, 0.0, 0.0),
			Vector3(22.0, 0.0, 3.0),
			Vector3(20.0, 0.0, -3.0),
			Vector3(20.0, 0.0, 3.0),
		]
	return out


static func wallrun_lanes() -> Array:
	return [
		{"pos": Vector3(-8.0, 2.5, 6.0), "length": 8.0, "dir": Vector3(1.0, 0.0, 0.0)},
		{"pos": Vector3(8.0, 2.5, -6.0), "length": 8.0, "dir": Vector3(1.0, 0.0, 0.0)},
		{"pos": Vector3(0.0, 3.0, 10.0), "length": 6.0, "dir": Vector3(0.0, 0.0, 1.0)},
	]


static func vault_covers() -> Array:
	return [
		{"pos": Vector3(-2.0, 0.0, 18.0), "rot": Vector3(0.0, 0.0, 0.0), "size": Vector3(1.5, 1.0, 1.0)},
		{"pos": Vector3(2.0, 0.0, 18.0), "rot": Vector3(0.0, 0.0, 0.0), "size": Vector3(1.5, 1.0, 1.0)},
		{"pos": Vector3(0.0, 0.0, 16.0), "rot": Vector3(0.0, 1.5708, 0.0), "size": Vector3(1.5, 1.0, 1.0)},
	]


static func mantle_blocks() -> Array:
	return [
		Vector3(-6.0, 0.0, 4.0),
		Vector3(6.0, 0.0, -4.0),
		Vector3(0.0, 0.0, 8.0),
	]


static func climb_surfaces() -> Array:
	return [
		{"pos": Vector3(-10.0, 0.0, 0.0), "normal": Vector3(1.0, 0.0, 0.0), "size": Vector3(0.5, 4.0, 6.0)},
		{"pos": Vector3(10.0, 0.0, 0.0), "normal": Vector3(-1.0, 0.0, 0.0), "size": Vector3(0.5, 4.0, 6.0)},
	]


static func skylights() -> Array:
	return [
		{"pos": Vector3(0.0, 6.0, 0.0), "size": Vector3(4.0, 0.2, 4.0)},
		{"pos": Vector3(0.0, 5.0, 12.0), "size": Vector3(3.0, 0.2, 3.0)},
	]


static func power_switches() -> Array:
	return [
		{"pos": Vector3(-12.0, 1.0, 0.0), "target": "west_hall"},
		{"pos": Vector3(12.0, 1.0, 0.0), "target": "east_hall"},
		{"pos": Vector3(0.0, 1.0, 18.0), "target": "vault"},
	]


static func lifts() -> Array:
	return [
		{"pos": Vector3(0.0, 0.0, 0.0), "dest": Vector3(0.0, 4.0, 0.0), "size": Vector3(3.0, 1.0, 3.0)},
	]


static func summary() -> Dictionary:
	return {
		"rooms": rooms().size(),
		"corridors": corridors().size(),
		"spawns_red": spawns(RED).size(),
		"spawns_blue": spawns(BLUE).size(),
		"wallrun_lanes": wallrun_lanes().size(),
		"vault_covers": vault_covers().size(),
		"mantle_blocks": mantle_blocks().size(),
		"climb_surfaces": climb_surfaces().size(),
		"skylights": skylights().size(),
		"power_switches": power_switches().size(),
		"lifts": lifts().size(),
	}
