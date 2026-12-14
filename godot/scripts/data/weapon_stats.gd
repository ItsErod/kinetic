## Autoload or child node: load via WeaponStats.new() or ResourceLoader.
class_name WeaponStats
extends Resource

enum FireMode { SEMI, AUTO, BURST }

@export var display_name: String = "Carbine"
@export var damage: float = 25.0
@export var headshot_mult: float = 2.0
@export var fire_rate_rpm: float = 600.0
@export var mag_size: int = 30
@export var reserve_ammo: int = 90
@export var reload_time: float = 2.0
@export var spread_hip: float = 0.05
@export var spread_ads: float = 0.01
@export var range_max: float = 100.0
@export var falloff_start: float = 30.0
@export var falloff_end: float = 80.0
@export var move_speed_mult: float = 0.9
@export var ads_time: float = 0.3
@export var fire_mode: FireMode = FireMode.AUTO

func seconds_per_shot() -> float:
	if fire_rate_rpm <= 0.0:
		return 1.0
	return 60.0 / fire_rate_rpm

func damage_at(distance: float, headshot: bool) -> float:
	var d := damage
	if headshot:
		d *= headshot_mult
	if distance > falloff_start and falloff_end > falloff_start:
		var t: float = clampf((distance - falloff_start) / (falloff_end - falloff_start), 0.0, 1.0)
		d *= 1.0 - t * 0.5
	return d

func dps() -> float:
	if fire_rate_rpm <= 0.0:
		return 0.0
	return damage * (fire_rate_rpm / 60.0)

func validate() -> Array:
	var warnings: Array = []
	if display_name.strip_edges().is_empty():
		warnings.append("display_name is empty")
	if damage <= 0.0:
		warnings.append("damage must be positive")
	if headshot_mult <= 0.0:
		warnings.append("headshot_mult must be positive")
	if fire_rate_rpm <= 0.0:
		warnings.append("fire_rate_rpm must be positive")
	if mag_size <= 0:
		warnings.append("mag_size must be positive")
	if reserve_ammo < 0:
		warnings.append("reserve_ammo must be non-negative")
	if reload_time <= 0.0:
		warnings.append("reload_time must be positive")
	if spread_hip < 0.0:
		warnings.append("spread_hip must be non-negative")
	if spread_ads < 0.0:
		warnings.append("spread_ads must be non-negative")
	if range_max <= 0.0:
		warnings.append("range_max must be positive")
	if falloff_start < 0.0:
		warnings.append("falloff_start must be non-negative")
	if falloff_end < falloff_start:
		warnings.append("falloff_end must be >= falloff_start")
	if move_speed_mult <= 0.0:
		warnings.append("move_speed_mult must be positive")
	if ads_time < 0.0:
		warnings.append("ads_time must be non-negative")
	return warnings

func to_dict() -> Dictionary:
	return {
		"display_name": display_name,
		"damage": damage,
		"headshot_mult": headshot_mult,
		"fire_rate_rpm": fire_rate_rpm,
		"mag_size": mag_size,
		"reserve_ammo": reserve_ammo,
		"reload_time": reload_time,
		"spread_hip": spread_hip,
		"spread_ads": spread_ads,
		"range_max": range_max,
		"falloff_start": falloff_start,
		"falloff_end": falloff_end,
		"move_speed_mult": move_speed_mult,
		"ads_time": ads_time,
		"fire_mode": fire_mode,
	}

static func from_dict(d: Dictionary) -> WeaponStats:
	var w := WeaponStats.new()
	if d.has("display_name"):
		w.display_name = str(d["display_name"])
	if d.has("damage"):
		w.damage = float(d["damage"])
	if d.has("headshot_mult"):
		w.headshot_mult = float(d["headshot_mult"])
	if d.has("fire_rate_rpm"):
		w.fire_rate_rpm = float(d["fire_rate_rpm"])
	if d.has("mag_size"):
		w.mag_size = int(d["mag_size"])
	if d.has("reserve_ammo"):
		w.reserve_ammo = int(d["reserve_ammo"])
	if d.has("reload_time"):
		w.reload_time = float(d["reload_time"])
	if d.has("spread_hip"):
		w.spread_hip = float(d["spread_hip"])
	if d.has("spread_ads"):
		w.spread_ads = float(d["spread_ads"])
	if d.has("range_max"):
		w.range_max = float(d["range_max"])
	if d.has("falloff_start"):
		w.falloff_start = float(d["falloff_start"])
	if d.has("falloff_end"):
		w.falloff_end = float(d["falloff_end"])
	if d.has("move_speed_mult"):
		w.move_speed_mult = float(d["move_speed_mult"])
	if d.has("ads_time"):
		w.ads_time = float(d["ads_time"])
	if d.has("fire_mode"):
		w.fire_mode = int(d["fire_mode"])
	return w

static func carbine_defaults() -> WeaponStats:
	var w := WeaponStats.new()
	w.display_name = "Carbine"
	w.damage = 25.0
	w.headshot_mult = 2.0
	w.fire_rate_rpm = 600.0
	w.mag_size = 30
	w.reserve_ammo = 90
	w.reload_time = 2.0
	w.spread_hip = 0.05
	w.spread_ads = 0.01
	w.range_max = 100.0
	w.falloff_start = 30.0
	w.falloff_end = 80.0
	w.move_speed_mult = 0.9
	w.ads_time = 0.3
	w.fire_mode = FireMode.AUTO
	return w
