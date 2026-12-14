## Autoload or static data file: weapon profiles for KINETIC M5.
extends RefCounted

const PROFILES: Dictionary = {
	"carbine": {
		"id": "carbine",
		"display_name": "M4 Carbine",
		"class": "assault_rifle",
		"hitscan": true,
		"alt_fire": "underbarrel flashlight",
		"rpm": 800.0,
		"magazine_size": 30,
		"damage": 25.0,
		"headshot_multiplier": 2.0,
		"reload_tactical": 2.0,
		"reload_empty": 2.5,
		"ads_time": 0.16,
		"ads_fov_multiplier": 0.8,
		"hip_spread": 2.2,
		"ads_spread": 0.15,
		"recoil_up": 0.9,
		"recoil_sideways": 0.35,
		"falloff_start": 30.0,
		"falloff_end": 80.0,
		"falloff_min_damage": 0.7,
	},
	"smg": {
		"id": "smg",
		"display_name": "SMG",
		"class": "smg",
		"hitscan": true,
		"alt_fire": "underbarrel flashlight",
		"rpm": 950.0,
		"magazine_size": 32,
		"damage": 18.0,
		"headshot_multiplier": 1.8,
		"reload_tactical": 1.6,
		"reload_empty": 2.0,
		"ads_time": 0.12,
		"ads_fov_multiplier": 0.85,
		"hip_spread": 3.0,
		"ads_spread": 0.25,
		"recoil_up": 0.6,
		"recoil_sideways": 0.5,
		"falloff_start": 15.0,
		"falloff_end": 40.0,
		"falloff_min_damage": 0.6,
	},
	"pistol": {
		"id": "pistol",
		"display_name": "Pistol",
		"class": "pistol",
		"hitscan": true,
		"alt_fire": "flashlight",
		"rpm": 400.0,
		"magazine_size": 12,
		"damage": 30.0,
		"headshot_multiplier": 2.0,
		"reload_tactical": 1.4,
		"reload_empty": 1.8,
		"ads_time": 0.1,
		"ads_fov_multiplier": 0.9,
		"hip_spread": 1.5,
		"ads_spread": 0.1,
		"recoil_up": 1.2,
		"recoil_sideways": 0.4,
		"falloff_start": 10.0,
		"falloff_end": 25.0,
		"falloff_min_damage": 0.7,
	},
	"shotgun": {
		"id": "shotgun",
		"display_name": "Pump Shotgun",
		"class": "shotgun",
		"hitscan": true,
		"alt_fire": "flashlight",
		"rpm": 60.0,
		"magazine_size": 6,
		"damage": 12.0,
		"pellets": 8,
		"headshot_multiplier": 1.5,
		"reload_tactical": 0.8,
		"reload_empty": 3.0,
		"ads_time": 0.2,
		"ads_fov_multiplier": 0.95,
		"hip_spread": 5.0,
		"ads_spread": 1.0,
		"recoil_up": 2.5,
		"recoil_sideways": 0.8,
		"falloff_start": 5.0,
		"falloff_end": 15.0,
		"falloff_min_damage": 0.5,
	},
	"marksman": {
		"id": "marksman",
		"display_name": "Marksman Rifle",
		"class": "marksman",
		"hitscan": true,
		"alt_fire": "scope zoom",
		"rpm": 250.0,
		"magazine_size": 12,
		"damage": 55.0,
		"headshot_multiplier": 2.5,
		"reload_tactical": 2.2,
		"reload_empty": 2.8,
		"ads_time": 0.25,
		"ads_fov_multiplier": 0.6,
		"hip_spread": 1.0,
		"ads_spread": 0.05,
		"recoil_up": 1.5,
		"recoil_sideways": 0.2,
		"falloff_start": 50.0,
		"falloff_end": 150.0,
		"falloff_min_damage": 0.8,
	},
}


static func get_profile(id: String) -> Dictionary:
	if PROFILES.has(id):
		return (PROFILES[id] as Dictionary).duplicate()
	return {}


static func all_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for key in PROFILES:
		ids.append(key)
	return ids


static func shot_interval(id: String) -> float:
	var p := get_profile(id)
	if p.is_empty():
		return 1.0
	var rpm: float = p.get("rpm", 600.0)
	if rpm <= 0.0:
		return 1.0
	return 60.0 / rpm


static func time_to_kill(id: String, distance: float, shots_headshot: int = 0) -> float:
	var p := get_profile(id)
	if p.is_empty():
		return INF
	var base_damage: float = p.get("damage", 10.0)
	var pellets: int = p.get("pellets", 1)
	var headshot_mult: float = p.get("headshot_multiplier", 1.0)
	var falloff_start: float = p.get("falloff_start", 100.0)
	var falloff_end: float = p.get("falloff_end", 200.0)
	var falloff_min: float = p.get("falloff_min_damage", 0.5)

	var per_shot_damage: float = base_damage * pellets
	if shots_headshot > 0:
		per_shot_damage *= headshot_mult

	if distance > falloff_start:
		var t: float = clampf((distance - falloff_start) / maxf(falloff_end - falloff_start, 0.001), 0.0, 1.0)
		var mult: float = lerpf(1.0, falloff_min, t)
		per_shot_damage *= mult

	if per_shot_damage <= 0.0:
		return INF
	var shots_needed: int = ceili(100.0 / per_shot_damage)
	var interval: float = shot_interval(id)
	return float(shots_needed) * interval


static func self_test() -> bool:
	for id in all_ids():
		var p := get_profile(id)
		if p.is_empty():
			return false
		if not p.has("id") or not p.has("display_name") or not p.has("class"):
			return false
		if not p.has("hitscan") or not p.has("rpm") or not p.has("magazine_size"):
			return false
		if not p.has("damage") or not p.has("reload_tactical") or not p.has("reload_empty"):
			return false
		if not p.has("ads_time") or not p.has("hip_spread") or not p.has("ads_spread"):
			return false
		if not p.has("recoil_up") or not p.has("recoil_sideways"):
			return false
		if not p.has("falloff_start") or not p.has("falloff_end"):
			return false
		var interval := shot_interval(id)
		if interval <= 0.0:
			return false
		var ttk := time_to_kill(id, 10.0)
		if ttk <= 0.0 or is_inf(ttk):
			return false
	return true
