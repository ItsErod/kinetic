extends RefCounted
## KINETIC mesh kit: static builders for the clean, realistic (Mirror's Edge 2008 style) shapes that Duet's code-built
## soldier, armor, viewmodel arms and weapons use until generated models exist (docs/kb/00-vision.md, 06-blender.md).
## Shapes: rounded_box (beveled edges that catch specular light), lathe (smooth swept limbs, barrels, helmets with
## creases kept sharp) and ellipsoid. Every vertex gets a normal and a UV, and finish() adds tangents so PBR normal
## maps work.
## Usage:
##   const MeshKit = preload("res://scripts/game/mesh_kit.gd")
##   var st := MeshKit.begin()
##   MeshKit.rounded_box(st, Transform3D(Basis(), Vector3(0, 1, 0)), Vector3(0.3, 0.2, 0.1), 0.02)
##   var mesh := MeshKit.finish(st)          # or MeshKit.finish(st, existing_array_mesh, material)
## Triangles wind the way Godot draws front faces (clockwise seen from outside); tri() fixes the order itself.

## Profile creases sharper than this (degrees) keep hard edges in lathe().
const CREASE_DEG := 38.0


static func begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


## Indexes, adds tangents and commits one surface. Returns the mesh (a new one when mesh is null).
static func finish(st: SurfaceTool, mesh: ArrayMesh = null, mat: Material = null) -> ArrayMesh:
	st.index()
	st.generate_tangents()
	var out := st.commit(mesh)
	if mat != null:
		out.surface_set_material(out.get_surface_count() - 1, mat)
	return out


## One triangle. Positions and normals go through xf. The corner order is swapped when needed so the face points
## the way its normals do.
static func tri(st: SurfaceTool, p: Array, n: Array, uv: Array, xf: Transform3D) -> void:
	var nb := xf.basis.inverse().transposed()
	var wp: Array[Vector3] = []
	var wn: Array[Vector3] = []
	for k in 3:
		wp.append(xf * (p[k] as Vector3))
		wn.append((nb * (n[k] as Vector3)).normalized())
	var face := (wp[1] - wp[0]).cross(wp[2] - wp[0])
	var order := [0, 1, 2]
	if face.dot(wn[0] + wn[1] + wn[2]) > 0.0:
		order = [0, 2, 1]
	for k in order:
		st.set_normal(wn[k])
		st.set_uv(uv[k])
		st.add_vertex(wp[k])


## Quad from four corners in ring order.
static func quad(st: SurfaceTool, p: Array, n: Array, uv: Array, xf: Transform3D) -> void:
	tri(st, [p[0], p[1], p[2]], [n[0], n[1], n[2]], [uv[0], uv[1], uv[2]], xf)
	tri(st, [p[0], p[2], p[3]], [n[0], n[2], n[3]], [uv[0], uv[2], uv[3]], xf)


## Box of the given size centered on xf's origin with rounded edges of radius (segs steps per bevel). taper scales
## the top face (x, z) relative to the bottom one, for limbs and plates that narrow.
static func rounded_box(st: SurfaceTool, xf: Transform3D, size: Vector3, radius: float, segs: int = 2,
		taper: Vector2 = Vector2.ONE) -> void:
	var half := size * 0.5
	var r := minf(radius, minf(half.x, minf(half.y, half.z)) * 0.95)
	var inner := half - Vector3(r, r, r)
	var cx := _bevel_coords(inner.x, r, segs)
	var cy := _bevel_coords(inner.y, r, segs)
	var cz := _bevel_coords(inner.z, r, segs)
	# Each face: its axis, sign and the two tangent axes.
	var faces := [[0, 1.0, 1, 2], [0, -1.0, 1, 2], [1, 1.0, 0, 2], [1, -1.0, 0, 2], [2, 1.0, 0, 1], [2, -1.0, 0, 1]]
	var lists := [cx, cy, cz]
	for f in faces:
		var axis: int = f[0]
		var sgn: float = f[1]
		var ua: int = f[2]
		var va: int = f[3]
		var lu: Array = lists[ua]
		var lv: Array = lists[va]
		var pts: Array = []
		var nrm: Array = []
		var uvs: Array = []
		for i in lu.size():
			var prow: Array = []
			var nrow: Array = []
			var urow: Array = []
			for j in lv.size():
				var v := Vector3.ZERO
				v[axis] = sgn * half[axis]
				v[ua] = float(lu[i])
				v[va] = float(lv[j])
				var inn := Vector3(clampf(v.x, -inner.x, inner.x), clampf(v.y, -inner.y, inner.y), clampf(v.z, -inner.z, inner.z))
				var d := v - inn
				var nn := d.normalized() if d.length() > 0.00001 else Vector3.ZERO
				if nn == Vector3.ZERO:
					nn[axis] = sgn
				var pos := inn + nn * r
				var t := (pos.y + half.y) / maxf(size.y, 0.0001)
				var sx := lerpf(1.0, taper.x, t)
				var sz := lerpf(1.0, taper.y, t)
				pos = Vector3(pos.x * sx, pos.y, pos.z * sz)
				prow.append(pos)
				nrow.append(nn)
				urow.append(Vector2((pos[ua] + half[ua]) / maxf(size[ua], 0.0001), (pos[va] + half[va]) / maxf(size[va], 0.0001)))
			pts.append(prow)
			nrm.append(nrow)
			uvs.append(urow)
		for i in lu.size() - 1:
			for j in lv.size() - 1:
				quad(st, [pts[i][j], pts[i + 1][j], pts[i + 1][j + 1], pts[i][j + 1]],
					[nrm[i][j], nrm[i + 1][j], nrm[i + 1][j + 1], nrm[i][j + 1]],
					[uvs[i][j], uvs[i + 1][j], uvs[i + 1][j + 1], uvs[i][j + 1]], xf)


## Sample coordinates along one box axis: the bevel arc at each end plus the flat middle.
static func _bevel_coords(ih: float, r: float, segs: int) -> Array:
	var out: Array = []
	for i in segs + 1:
		out.append(-ih - r * cos((PI * 0.5) * float(i) / float(segs)))
	for i in segs + 1:
		out.append(ih + r * cos((PI * 0.5) * float(segs - i) / float(segs)))
	return out


## Swept shape around the local Y axis. profile is an Array of Vector3 (y, radius x, radius z) from top to bottom;
## a radius of 0 closes the shape at that end. Bands meeting at a crease sharper than CREASE_DEG keep a hard edge.
## arc limits the sweep (radians, full circle by default) for open shells like a helmet brim.
static func lathe(st: SurfaceTool, xf: Transform3D, profile: Array, sides: int = 12, arc: float = TAU,
		arc_start: float = 0.0) -> void:
	var rings := profile.size()
	if rings < 2:
		return
	var full := absf(arc - TAU) < 0.0001
	var cols := sides if full else sides + 1
	var pos: Array = []
	for i in rings:
		var pr: Vector3 = profile[i]
		var row: Array = []
		for j in cols:
			var a := arc_start + arc * float(j) / float(sides)
			row.append(Vector3(sin(a) * pr.y, pr.x, -cos(a) * pr.z))
		pos.append(row)
	# Band directions down the profile (in the radius, y plane) decide the creases.
	var band_dir: Array = []
	for b in rings - 1:
		var p0: Vector3 = profile[b]
		var p1: Vector3 = profile[b + 1]
		band_dir.append(Vector2((p1.y + p1.z) * 0.5 - (p0.y + p0.z) * 0.5, p1.x - p0.x).normalized())
	var cos_crease := cos(deg_to_rad(CREASE_DEG))
	for b in rings - 1:
		var rows := [b, b + 1]
		var vn: Array = []
		for k in 2:
			var i: int = rows[k]
			var nrow: Array = []
			for j in cols:
				nrow.append(_lathe_normal(pos, profile, band_dir, i, j, b, cols, full, cos_crease))
			vn.append(nrow)
		for j in sides:
			var j1 := (j + 1) % cols if full else j + 1
			var u0 := float(j) / float(sides)
			var u1 := float(j + 1) / float(sides)
			var v0 := float(b) / float(rings - 1)
			var v1 := float(b + 1) / float(rings - 1)
			var p00: Vector3 = pos[b][j]
			var p01: Vector3 = pos[b][j1]
			var p10: Vector3 = pos[b + 1][j]
			var p11: Vector3 = pos[b + 1][j1]
			var top_closed := (profile[b] as Vector3).y <= 0.0 and (profile[b] as Vector3).z <= 0.0
			var bot_closed := (profile[b + 1] as Vector3).y <= 0.0 and (profile[b + 1] as Vector3).z <= 0.0
			if top_closed and bot_closed:
				continue
			if top_closed:
				tri(st, [p00, p10, p11], [vn[0][j], vn[1][j], vn[1][j1]], [Vector2(u0, v0), Vector2(u0, v1), Vector2(u1, v1)], xf)
			elif bot_closed:
				tri(st, [p00, p10, p01], [vn[0][j], vn[1][j], vn[0][j1]], [Vector2(u0, v0), Vector2(u0, v1), Vector2(u1, v0)], xf)
			else:
				quad(st, [p00, p10, p11, p01], [vn[0][j], vn[1][j], vn[1][j1], vn[0][j1]],
					[Vector2(u0, v0), Vector2(u0, v1), Vector2(u1, v1), Vector2(u1, v0)], xf)


## Vertex normal for ring i, column j as seen from band b (smoothed with the neighbour band unless creased).
static func _lathe_normal(pos: Array, profile: Array, band_dir: Array, i: int, j: int, b: int, cols: int, full: bool,
		cos_crease: float) -> Vector3:
	var rings := pos.size()
	var pr: Vector3 = profile[i]
	if pr.y <= 0.0 and pr.z <= 0.0:
		var other: Vector3 = profile[i + 1] if i == 0 else profile[i - 1]
		return Vector3.UP if pr.x > other.x else Vector3.DOWN
	var other_band := b - 1 if i == b else b + 1
	var use: Array = [b]
	if other_band >= 0 and other_band < rings - 1:
		var d0: Vector2 = band_dir[b]
		var d1: Vector2 = band_dir[other_band]
		if d0.dot(d1) >= cos_crease:
			use.append(other_band)
	var jp := (j + 1) % cols if full else mini(j + 1, cols - 1)
	var jm := (j - 1 + cols) % cols if full else maxi(j - 1, 0)
	var around: Vector3 = (pos[i][jp] as Vector3) - (pos[i][jm] as Vector3)
	var n := Vector3.ZERO
	for bb in use:
		var down: Vector3 = (pos[bb + 1][j] as Vector3) - (pos[bb][j] as Vector3)
		var c := around.cross(down)
		if c.length() > 0.0000001:
			n += c.normalized()
	if n.length() < 0.000001:
		var p: Vector3 = pos[i][j]
		return Vector3(p.x, 0, p.z).normalized()
	n = n.normalized()
	var p2: Vector3 = pos[i][j]
	if n.dot(Vector3(p2.x, 0, p2.z)) < 0.0:
		n = -n
	return n


## Ellipsoid centered on xf's origin. y_from and y_to (-1 to 1) cut it into a shell, for helmets and visors.
static func ellipsoid(st: SurfaceTool, xf: Transform3D, radii: Vector3, sides: int = 14, rings: int = 8,
		y_from: float = -1.0, y_to: float = 1.0, arc: float = TAU, arc_start: float = 0.0) -> void:
	var prof: Array = []
	var a0 := asin(clampf(y_to, -1.0, 1.0))
	var a1 := asin(clampf(y_from, -1.0, 1.0))
	for i in rings + 1:
		var a := lerpf(a0, a1, float(i) / float(rings))
		var c := cos(a)
		if absf(c) < 0.0001:
			c = 0.0
		prof.append(Vector3(sin(a) * radii.y, c * radii.x, c * radii.z))
	lathe(st, xf, prof, sides, arc, arc_start)


## Simple closed cylinder along local Y with hard rims, for barrels, pins and sights.
static func cylinder(st: SurfaceTool, xf: Transform3D, r: float, h: float, sides: int = 12, r_bottom: float = -1.0) -> void:
	var rb := r if r_bottom < 0.0 else r_bottom
	lathe(st, xf, [Vector3(h * 0.5, 0, 0), Vector3(h * 0.5, r, r), Vector3(-h * 0.5, rb, rb), Vector3(-h * 0.5, 0, 0)], sides)


## Basis that turns local +Y onto dir (for laying cylinders and lathes along any axis).
static func along(dir: Vector3, origin: Vector3) -> Transform3D:
	var y := dir.normalized()
	var ref := Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.95 else Vector3.RIGHT
	var x := ref.cross(y).normalized()
	var z := x.cross(y).normalized()
	return Transform3D(Basis(x, y, z), origin)


## Triangle count of a mesh (all surfaces).
static func tri_count(mesh: Mesh) -> int:
	var total := 0
	if mesh == null:
		return 0
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if idx.size() > 0:
			total += idx.size() / 3
		else:
			total += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return total


## Shared surface detail: a small tiling noise normal map and a roughness breakup map, generated once.
static var _detail_normal: NoiseTexture2D = null
static var _detail_rough: NoiseTexture2D = null


static func detail_normal() -> NoiseTexture2D:
	if _detail_normal == null:
		var n := FastNoiseLite.new()
		n.frequency = 0.09
		n.fractal_octaves = 3
		var t := NoiseTexture2D.new()
		t.width = 256
		t.height = 256
		t.seamless = true
		t.as_normal_map = true
		t.bump_strength = 2.0
		t.noise = n
		_detail_normal = t
	return _detail_normal


static func detail_roughness() -> NoiseTexture2D:
	if _detail_rough == null:
		var n := FastNoiseLite.new()
		n.frequency = 0.03
		n.fractal_octaves = 2
		var t := NoiseTexture2D.new()
		t.width = 256
		t.height = 256
		t.seamless = true
		t.noise = n
		_detail_rough = t
	return _detail_rough


## A physically based material. kind picks the preset: fabric, polymer, painted, gunmetal, rubber, glass, visor,
## emissive. tint overrides the base colour.
static func pbr(kind: String, tint: Color = Color(0, 0, 0, 0)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	match kind:
		"fabric":
			m.albedo_color = Color(0.26, 0.27, 0.27)
			m.roughness = 0.88
			m.normal_enabled = true
			m.normal_texture = detail_normal()
			m.normal_scale = 0.15
			m.uv1_scale = Vector3(10, 10, 10)
		"polymer":
			m.albedo_color = Color(0.11, 0.115, 0.12)
			m.roughness = 0.58
			m.roughness_texture = detail_roughness()
			m.uv1_scale = Vector3(3, 3, 3)
		"painted":
			m.albedo_color = Color(0.68, 0.69, 0.68)
			m.roughness = 0.4
			m.metallic = 0.0
			m.clearcoat_enabled = true
			m.clearcoat = 0.25
			m.clearcoat_roughness = 0.35
			m.roughness_texture = detail_roughness()
			m.uv1_scale = Vector3(2, 2, 2)
		"gunmetal":
			m.albedo_color = Color(0.2, 0.205, 0.21)
			m.metallic = 0.55
			m.roughness = 0.4
			m.roughness_texture = detail_roughness()
			m.uv1_scale = Vector3(4, 4, 4)
		"rubber":
			m.albedo_color = Color(0.06, 0.06, 0.065)
			m.roughness = 0.82
		"glass":
			m.albedo_color = Color(0.05, 0.07, 0.08, 0.35)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.metallic = 0.4
			m.roughness = 0.04
		"visor":
			m.albedo_color = Color(0.04, 0.045, 0.05)
			m.metallic = 0.9
			m.roughness = 0.06
			m.emission_enabled = true
			m.emission_energy_multiplier = 1.2
		"emissive":
			m.albedo_color = Color(1, 1, 1)
			m.emission_enabled = true
			m.emission_energy_multiplier = 4.0
			m.roughness = 0.3
		_:
			m.albedo_color = Color(0.5, 0.5, 0.5)
			m.roughness = 0.6
	if tint.a > 0.0:
		m.albedo_color = Color(tint.r, tint.g, tint.b, m.albedo_color.a)
	return m
