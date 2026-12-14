extends CanvasLayer
## KINETIC visor HUD (rerouted job c57, inbox M17). Joins group "visor_hud". A helmet visor overlay: glass, curved
## frame and damage flicker in one canvas shader (shaders/visor.gdshader), plus thin lines drawn in code: a live speed
## readout, a compass strip, and health and shield arcs. Lines draw in over BOOT_TIME on spawn. Ammo stays on the
## weapon, so there is no ammo counter here.
## Colours are the player's: settings file user://settings.cfg, section "tablet_settings", keys hud_color (html,
## default 4de6ff), hud_accent (default ff4033), hud_opacity (0.3 to 1.0, default 0.85), helmet_frame (default true).
##   set_style(key, value)   live change (settings_store.apply_key forwards hud_* keys and helmet_frame here)
##   get_style(key)          the current value (hud_color and hud_accent come back as html strings)
##   load_settings(path)     reads the file again
## Sources (duck typed, all optional): group "player" (velocity, a child with health and max_health, and shield and
## max_shield when it has them; its damaged signal starts the flicker), group "player_camera" (compass heading).
## While a tablet is up (group "tablet_up", or a tablet_rig outside the ready room that is raised) the HUD fades to
## TABLET_FADE of its opacity. hud.gd is not edited. Wiring: PARTS entry "res://scripts/ui/visor_hud.gd".

const SETTINGS_PATH := "user://settings.cfg"
const SECTION := "tablet_settings"
const DEFAULTS := {"hud_color": "4de6ff", "hud_accent": "ff4033", "hud_opacity": 0.85, "helmet_frame": true}
const BOOT_TIME := 0.8
const GLITCH_TIME := 0.45
const TABLET_FADE := 0.2
const FADE_SPEED := 6.0
const SHADER_PATH := "res://shaders/visor.gdshader"

var hud_color := Color("4de6ff")
var hud_accent := Color("ff4033")
var hud_opacity := 0.85
var helmet_frame := true

var glass: ColorRect
var lines: Control
var boot := 0.0
var glitch := 0.0
var fade := 1.0
var speed := 0.0
var heading_deg := 0.0
var health_frac := 1.0
var shield_frac := -1.0
var _mat: ShaderMaterial
var _hooked: Dictionary = {}


func _init() -> void:
	name = "VisorHUD"
	layer = 5
	add_to_group("visor_hud")
	glass = ColorRect.new()
	glass.name = "Glass"
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glass.set_anchors_preset(Control.PRESET_FULL_RECT)
	if ResourceLoader.exists(SHADER_PATH):
		_mat = ShaderMaterial.new()
		_mat.shader = load(SHADER_PATH) as Shader
		glass.material = _mat
	else:
		glass.color = Color(0, 0, 0, 0)
	add_child(glass)
	lines = Lines.new()
	lines.name = "Lines"
	lines.set("hud", self)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(lines)


func _ready() -> void:
	load_settings()
	restart_boot()


func restart_boot() -> void:
	boot = 0.0


func load_settings(path: String = SETTINGS_PATH) -> void:
	var cf := ConfigFile.new()
	var loaded := cf.load(path) == OK
	for key in DEFAULTS:
		var v: Variant = cf.get_value(SECTION, key, DEFAULTS[key]) if loaded else DEFAULTS[key]
		set_style(key, v)


func set_style(key: String, value: Variant) -> void:
	match key:
		"hud_color":
			hud_color = _color(value, hud_color)
		"hud_accent":
			hud_accent = _color(value, hud_accent)
		"hud_opacity":
			hud_opacity = clampf(float(value), 0.3, 1.0)
		"helmet_frame":
			helmet_frame = bool(value)
		_:
			return
	_push()


func get_style(key: String) -> Variant:
	match key:
		"hud_color":
			return hud_color.to_html(false)
		"hud_accent":
			return hud_accent.to_html(false)
		"hud_opacity":
			return hud_opacity
		"helmet_frame":
			return helmet_frame
	return null


static func _color(v: Variant, fallback: Color) -> Color:
	if v is Color:
		return v
	var s := str(v).strip_edges().trim_prefix("#")
	return Color.from_string(s, fallback) if Color.html_is_valid(s) else fallback


## The opacity actually used: the player's choice, faded while a tablet is up.
func effective_opacity() -> float:
	return hud_opacity * fade


## Starts the damage flicker (also called from the player's damaged signal).
func hit(strength: float = 1.0) -> void:
	glitch = maxf(glitch, clampf(strength, 0.0, 1.0))


func tablet_up() -> bool:
	if not is_inside_tree():
		return false
	if not get_tree().get_nodes_in_group("tablet_up").is_empty():
		return true
	if get_tree().get_first_node_in_group("ready_room") != null:
		return false
	for r in get_tree().get_nodes_in_group("tablet_rig"):
		if r.has_method("progress") and float(r.call("progress")) > 0.5:
			return true
	return false


func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	boot = minf(boot + delta / BOOT_TIME, 1.0)
	glitch = maxf(glitch - delta / GLITCH_TIME, 0.0)
	var target := TABLET_FADE if tablet_up() else 1.0
	fade = move_toward(fade, target, delta * FADE_SPEED)
	_read_sources()
	_push()
	lines.queue_redraw()


func _read_sources() -> void:
	if not is_inside_tree():
		return
	var p := get_tree().get_first_node_in_group("player")
	if p != null:
		var v: Variant = p.get("velocity")
		if v is Vector3:
			speed = Vector2((v as Vector3).x, (v as Vector3).z).length()
		for c in p.get_children():
			if c.get("health") != null and c.get("max_health") != null:
				health_frac = clampf(float(c.get("health")) / maxf(float(c.get("max_health")), 0.001), 0.0, 1.0)
				if c.get("shield") != null and c.get("max_shield") != null:
					shield_frac = clampf(float(c.get("shield")) / maxf(float(c.get("max_shield")), 0.001), 0.0, 1.0)
				if not _hooked.has(c) and c.has_signal("damaged"):
					_hooked[c] = true
					c.connect("damaged", _on_damaged)
				break
	var cam := get_tree().get_first_node_in_group("player_camera") as Node3D
	if cam != null and cam.is_inside_tree():
		var f := -cam.global_transform.basis.z
		heading_deg = fposmod(rad_to_deg(atan2(f.x, -f.z)), 360.0)


func _on_damaged(amount: float = 10.0, _a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
	hit(clampf(amount / 40.0, 0.35, 1.0))


func _push() -> void:
	if _mat == null:
		return
	_mat.set_shader_parameter("hud_color", hud_color)
	_mat.set_shader_parameter("accent_color", hud_accent)
	_mat.set_shader_parameter("opacity", effective_opacity())
	_mat.set_shader_parameter("frame_on", 1.0 if helmet_frame else 0.0)
	_mat.set_shader_parameter("boot", boot)
	_mat.set_shader_parameter("glitch", glitch)
	var vs := glass.size
	if vs.y > 0.0:
		_mat.set_shader_parameter("aspect", vs.x / vs.y)


## The line work: speed, compass strip, health and shield arcs. Thin, drawn in with the boot sweep.
class Lines extends Control:
	var hud: Object = null

	func _draw() -> void:
		if hud == null:
			return
		var s := size
		if s.x <= 0.0 or s.y <= 0.0:
			return
		var k := float(hud.get("boot"))
		var col: Color = hud.get("hud_color")
		var acc: Color = hud.get("hud_accent")
		col.a = float(hud.call("effective_opacity"))
		acc.a = col.a
		var font := ThemeDB.fallback_font
		var u := s.y / 1080.0
		# Compass strip, top centre: ticks every 15 degrees over a 120 degree window.
		var cx := s.x * 0.5
		var cy := 46.0 * u
		var half := 260.0 * u * k
		draw_line(Vector2(cx - half, cy), Vector2(cx + half, cy), col, maxf(1.0, 1.5 * u))
		var hd := float(hud.get("heading_deg"))
		for i in range(-4, 5):
			var deg := (floorf(hd / 15.0) + i) * 15.0
			var x := cx + (deg - hd) / 60.0 * 260.0 * u
			if absf(x - cx) > half:
				continue
			var major := int(fposmod(deg, 90.0)) == 0
			draw_line(Vector2(x, cy), Vector2(x, cy - (14.0 if major else 7.0) * u), col, maxf(1.0, u))
			if major:
				var label: String = ["N", "E", "S", "W"][int(fposmod(deg, 360.0) / 90.0) % 4]
				draw_string(font, Vector2(x - 6.0 * u, cy - 18.0 * u), label, HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * u), col)
		draw_line(Vector2(cx, cy + 4.0 * u), Vector2(cx, cy + 12.0 * u), acc, maxf(1.0, 2.0 * u))
		# Speed readout, lower left.
		var sp := float(hud.get("speed"))
		var spos := Vector2(s.x * 0.12, s.y * 0.86)
		draw_string(font, spos, "%d" % roundi(sp * 3.6), HORIZONTAL_ALIGNMENT_LEFT, -1, int(34 * u), col)
		draw_string(font, spos + Vector2(0, 20.0 * u), "KM/H", HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * u), col)
		draw_line(spos + Vector2(0, 28.0 * u), spos + Vector2(120.0 * u * k, 28.0 * u), col, maxf(1.0, u))
		# Health and shield arcs, lower right, sweeping up from the bottom.
		var centre := Vector2(s.x * 0.86, s.y * 0.84)
		var r := 64.0 * u
		var start := PI * 0.5
		var span := PI * 0.75 * k
		var hf := float(hud.get("health_frac"))
		var dim := Color(col, col.a * 0.25)
		draw_arc(centre, r, start, start + span, 32, dim, maxf(2.0, 4.0 * u))
		draw_arc(centre, r, start, start + span * hf, 32, acc if hf < 0.3 else col, maxf(2.0, 4.0 * u))
		var sf := float(hud.get("shield_frac"))
		if sf >= 0.0:
			draw_arc(centre, r + 9.0 * u, start, start + span, 32, dim, maxf(1.0, 2.0 * u))
			draw_arc(centre, r + 9.0 * u, start, start + span * sf, 32, col, maxf(1.0, 2.0 * u))
