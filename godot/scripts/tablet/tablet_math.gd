extends RefCounted
## KINETIC tablet maths (rerouted job c50, inbox M10). Pure static helpers, no nodes, so they are easy to test.
##   ray_hit_quad(origin, dir, quad_xform, quad_size) -> {"hit": bool, "uv": Vector2, "point": Vector3, "distance": float}
##       The quad lies in its local XY plane, centred on the origin, facing +Z (the QuadMesh convention). uv (0, 0) is the
##       top left corner, (1, 1) the bottom right, matching QuadMesh UVs and Control pixel space.
##   uv_to_pixel(uv, viewport_size) -> Vector2
##   sway_offset(t, amp) -> Vector3 (a slow figure of eight in metres), breathing(t) -> float (-1 to 1 at 0.25 Hz)
##   self_test() -> bool runs the built in checks (the smoke log prints the result through tablet_device).

const TabletTuning = preload("res://scripts/tablet/tablet_tuning.gd")


static func ray_hit_quad(ray_origin: Vector3, ray_dir: Vector3, quad_xform: Transform3D, quad_size: Vector2) -> Dictionary:
	var miss := {"hit": false, "uv": Vector2(-1, -1), "point": Vector3.ZERO, "distance": -1.0}
	if ray_dir.length_squared() < 1e-12 or quad_size.x <= 0.0 or quad_size.y <= 0.0:
		return miss
	var inv := quad_xform.affine_inverse()
	var o := inv * ray_origin
	var d := inv.basis * ray_dir
	if absf(d.z) < 1e-9:
		return miss
	var t := -o.z / d.z
	if t < 0.0:
		return miss
	var p := o + d * t
	var u := p.x / quad_size.x + 0.5
	var v := 0.5 - p.y / quad_size.y
	if u < 0.0 or u > 1.0 or v < 0.0 or v > 1.0:
		return miss
	var world := quad_xform * p
	return {"hit": true, "uv": Vector2(u, v), "point": world, "distance": ray_origin.distance_to(world)}


static func uv_to_pixel(uv: Vector2, viewport_size: Vector2) -> Vector2:
	return Vector2(clampf(uv.x, 0.0, 1.0) * viewport_size.x, clampf(uv.y, 0.0, 1.0) * viewport_size.y)


## A slow figure of eight (x side to side, y half speed up and down), amp metres at most, plus a little drift in z.
static func sway_offset(t: float, amp: float) -> Vector3:
	var w := TAU * TabletTuning.SWAY_HZ
	return Vector3(sin(w * t), sin(2.0 * w * t) * 0.5, sin(w * t * 0.7 + 1.3) * 0.3) * amp


## Breathing: a smooth -1 to 1 curve at BREATH_HZ, eased so the top and bottom of a breath linger a little.
static func breathing(t: float) -> float:
	var s := sin(TAU * TabletTuning.BREATH_HZ * t)
	return s * (1.0 - 0.25 * s * s) / 0.75


static func self_test() -> bool:
	var ok := true
	var size := Vector2(0.16, 0.1)
	# 1: straight on through the centre.
	var r := ray_hit_quad(Vector3(0, 0, 1), Vector3(0, 0, -1), Transform3D.IDENTITY, size)
	ok = ok and bool(r.hit) and (r.uv as Vector2).is_equal_approx(Vector2(0.5, 0.5))
	# 2: top left corner area maps near uv (0, 0).
	r = ray_hit_quad(Vector3(-0.079, 0.0495, 1), Vector3(0, 0, -1), Transform3D.IDENTITY, size)
	ok = ok and bool(r.hit) and (r.uv as Vector2).x < 0.01 and (r.uv as Vector2).y < 0.01
	# 3: outside the quad misses.
	r = ray_hit_quad(Vector3(0.2, 0, 1), Vector3(0, 0, -1), Transform3D.IDENTITY, size)
	ok = ok and not bool(r.hit)
	# 4: pointing away misses.
	r = ray_hit_quad(Vector3(0, 0, 1), Vector3(0, 0, 1), Transform3D.IDENTITY, size)
	ok = ok and not bool(r.hit)
	# 5: a rotated and moved quad still maps its right edge to u near 1.
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(30)), Vector3(1, 2, -3))
	var target := xf * Vector3(0.079, 0, 0)
	r = ray_hit_quad(target + xf.basis.z * 0.5, -xf.basis.z, xf, size)
	ok = ok and bool(r.hit) and absf((r.uv as Vector2).x - 0.99375) < 0.001
	# 6: uv to pixel.
	ok = ok and uv_to_pixel(Vector2(0.25, 0.5), Vector2(1280, 800)).is_equal_approx(Vector2(320, 400))
	# 7: curves stay in range.
	for i in 50:
		var t := i * 0.37
		ok = ok and absf(breathing(t)) <= 1.0001 and sway_offset(t, 0.01).length() <= 0.0121
	# 8: breathing repeats every 4 s at 0.25 Hz.
	ok = ok and absf(breathing(1.0) - breathing(5.0)) < 1e-4
	return ok
