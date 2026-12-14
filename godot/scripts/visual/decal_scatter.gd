extends Node3D

const SEED := 51017
const LIMIT := 96
const WALL_HEIGHT := 2.5
const FLOOR_WIDTH := 3.0
const FLOOR_THICKNESS := 1.5
const FLOOR_TOLERANCE := 0.25
const FLOOR_STEP := 12.0
const OIL_WIDTH := Vector2(1.5, 3.0)
const GRIME_STEP := Vector2(6.0, 10.0)
const STREAK_STEP := Vector2(12.0, 18.0)
const GRIME_SIZE := Vector2(2.5, 1.2)
const STREAK_SIZE := Vector2(0.8, 2.5)
const SCORCH_SIZE := Vector2(2.0, 2.0)
const SCORCH_COUNT := Vector2i(3, 5)
const DEPTH := 0.24
const LANES := [Rect2(-8, -55, 16, 50), Rect2(-10, 30, 20, 28)]
const FADE_START := 25.0
const FADE_LENGTH := 10.0
const EDGE_FADE := 0.3
const NORMAL_FADE := 0.4
const GREY := Vector2(0.1, 0.35)
const PIXELS := 256
const DECAL_DIR := "res://assets/local/textures/decals/"
const ATLAS_GRID := 2
const MASKS := ["grime", "streak", "scorch", "crack"]
const NOISE_FREQUENCY := 0.035
const NOISE_OCTAVES := 4

static var _procedural: Dictionary = {}
var _textures: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _count := 0


func _ready() -> void:
	add_to_group("decal_scatter")
	for frame in 2:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	_rng.seed = SEED
	_load_textures()
	_scatter()
	print("DECAL_SCATTER decals=%d" % _count)


func _scatter() -> void:
	var grime: Array[Transform3D] = []
	var streaks: Array[Transform3D] = []
	var scorches: Array[Transform3D] = []
	for node in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		var box := mesh_node.mesh as BoxMesh
		if box == null or not mesh_node.is_visible_in_tree():
			continue
		var pose := mesh_node.global_transform
		var size := box.size * pose.basis.get_scale().abs()
		if size.x <= 0.0 or size.y <= 0.0 or size.z <= 0.0:
			continue
		var along := pose.basis.x.normalized()
		var normal := pose.basis.z.normalized()
		if size.z > size.x:
			size = Vector3(size.z, size.y, size.x)
			along = normal
			normal = pose.basis.x.normalized()
		if size.y > WALL_HEIGHT:
			# The broad face looking toward the hub is the playable side.
			if normal.dot(pose.origin) > 0.0:
				normal = -normal
			var face := Transform3D(Basis(Vector3.UP.cross(normal), normal, Vector3.DOWN),
					pose.origin + normal * size.z * 0.5)
			_wall_row(grime, face, size, GRIME_SIZE, GRIME_STEP, true)
			_wall_row(streaks, face, size, STREAK_SIZE, STREAK_STEP, false)
			_scorch_spots(scorches, face, size)
		elif size.z >= FLOOR_WIDTH and size.y <= FLOOR_THICKNESS:
			var top := pose.origin + Vector3.UP * size.y * 0.5
			if absf(top.y) <= FLOOR_TOLERANCE:
				_floor_stains(top, along, normal, size)

	var target := _rng.randi_range(SCORCH_COUNT.x, SCORCH_COUNT.y)
	while not scorches.is_empty() and _count < LIMIT and target > 0:
		_place(_take_random(scorches), SCORCH_SIZE, "scorch")
		target -= 1
	# Sample without replacement so long walls share the remaining budget.
	while _count < LIMIT and not (grime.is_empty() and streaks.is_empty()):
		if _rng.randi_range(1, grime.size() + streaks.size()) <= grime.size():
			_place(_take_random(grime), GRIME_SIZE, "grime")
		else:
			_place(_take_random(streaks), STREAK_SIZE, "streak")


func _take_random(spots: Array[Transform3D]) -> Transform3D:
	var index := _rng.randi_range(0, spots.size() - 1)
	var spot := spots[index]
	spots[index] = spots.back()
	spots.pop_back()
	return spot


func _wall_row(spots: Array[Transform3D], face: Transform3D, size: Vector3,
		mark: Vector2, step: Vector2, base: bool) -> void:
	var extent := (size.x - mark.x) * 0.5
	var height := (size.y - mark.y) * 0.5
	var offset := -extent + minf(maxf(extent, 0.0), _rng.randf() * step.x)
	while offset <= extent:
		var spot := face.translated_local(Vector3(offset, 0, height if base else -height))
		if _outside_lanes(spot, mark.x):
			spots.append(spot)
		offset += _rng.randf_range(step.x, step.y)


func _scorch_spots(spots: Array[Transform3D], face: Transform3D, size: Vector3) -> void:
	if size.x < SCORCH_SIZE.x:
		return
	var span := Vector2(size.x, size.y) - SCORCH_SIZE
	for i in SCORCH_COUNT.y:
		var offset := Vector2(_rng.randf() - 0.5, _rng.randf() - 0.5) * span
		var spot := face.translated_local(Vector3(offset.x, 0, offset.y))
		if _outside_lanes(spot, SCORCH_SIZE.x):
			spots.append(spot)


func _outside_lanes(spot: Transform3D, width: float) -> bool:
	var bounds := spot.basis.x.abs() * width + spot.basis.y.abs() * DEPTH
	var footprint := Vector2(bounds.x, bounds.z)
	var area := Rect2(Vector2(spot.origin.x, spot.origin.z) - footprint * 0.5, footprint)
	for lane in LANES:
		if area.intersects(lane, true):
			return false
	return true


func _floor_stains(top: Vector3, along: Vector3, across: Vector3, size: Vector3) -> void:
	var count := maxi(1, floori(size.x / FLOOR_STEP))
	for i in count:
		if _count >= LIMIT:
			return
		var width := _rng.randf_range(OIL_WIDTH.x, OIL_WIDTH.y)
		var offset := (i - (count - 1) * 0.5) * FLOOR_STEP
		var lateral := (_rng.randf() - 0.5) * (size.z - width)
		var point := top + along * offset + across * lateral
		var rotation_basis := Basis(Vector3.UP, _rng.randf_range(0.0, TAU))
		_place(Transform3D(rotation_basis, point), Vector2.ONE * width, "oil")


func _place(pose: Transform3D, size: Vector2, kind: String) -> void:
	var decal := Decal.new()
	decal.size = Vector3(size.x, DEPTH, size.y)
	decal.texture_albedo = _textures[kind]
	var shade := _rng.randf_range(GREY.x, GREY.y)
	decal.modulate = Color(shade, shade, shade)
	decal.emission_energy = 0.0
	decal.distance_fade_enabled = true
	decal.distance_fade_begin = FADE_START
	decal.distance_fade_length = FADE_LENGTH
	decal.upper_fade = EDGE_FADE
	decal.lower_fade = EDGE_FADE
	decal.normal_fade = NORMAL_FADE
	decal.transform = global_transform.affine_inverse() * pose
	add_child(decal)
	_count += 1


func _load_textures() -> void:
	if DirAccess.dir_exists_absolute(DECAL_DIR):
		var files := ResourceLoader.list_directory(DECAL_DIR)
		files.sort()
		for file in files:
			var path := DECAL_DIR + file
			if not ResourceLoader.exists(path):
				continue
			var texture := ResourceLoader.load(path) as Texture2D
			if texture == null:
				continue
			var image := texture.get_image()
			if image == null or image.is_empty():
				continue
			if image.is_compressed() and image.decompress() != OK:
				continue
			if image.detect_alpha() == Image.ALPHA_NONE:
				continue
			var label := file.to_lower()
			if label.contains("atlas") and not texture is AtlasTexture:
				# Unlabelled sheets use MASKS order, left to right, then down.
				var tile := image.get_size() / ATLAS_GRID
				if tile.x < 1 or tile.y < 1:
					continue
				for i in MASKS.size():
					var cell := Vector2i(i % ATLAS_GRID, floori(float(i) / ATLAS_GRID))
					var region := image.get_region(Rect2i(cell * tile, tile))
					_textures[MASKS[i]] = _local_mask(region)
			else:
				for kind in ["grime", "streak", "scorch", "oil"]:
					if label.contains(kind):
						_textures[kind] = _local_mask(image)
	for kind in ["grime", "streak", "scorch"]:
		if not _textures.has(kind):
			_textures[kind] = _mask(kind)
	if not _textures.has("oil"):
		_textures["oil"] = _mask("grime")


static func _local_mask(image: Image) -> ImageTexture:
	# Keep only opacity so local art cannot tint the surface.
	image.convert(Image.FORMAT_RGBA8)
	image.resize(PIXELS, PIXELS)
	for y in PIXELS:
		for x in PIXELS:
			var border := mini(mini(x, y), PIXELS - 1 - maxi(x, y))
			var alpha := image.get_pixel(x, y).a * smoothstep(0.0, PIXELS * 0.1, border)
			image.set_pixel(x, y, Color(1, 1, 1, alpha))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


static func _mask(kind: String) -> ImageTexture:
	if not _procedural.has(kind):
		_build_masks()
	return _procedural[kind]


static func _build_masks() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = SEED
	noise.frequency = NOISE_FREQUENCY
	noise.fractal_octaves = NOISE_OCTAVES
	var images: Array[Image] = []
	for kind in MASKS:
		images.append(Image.create(PIXELS, PIXELS, false, Image.FORMAT_RGBA8))
	for y in PIXELS:
		var v := (y + 0.5) / PIXELS
		var dy := v * 2.0 - 1.0
		var branch := noise.get_noise_1d(y) * 0.55
		for x in PIXELS:
			var dx := (x + 0.5) * 2.0 / PIXELS - 1.0
			var r := sqrt(dx * dx + dy * dy)
			var grain := noise.get_noise_2d(x, y)
			var edge := 1.0 - smoothstep(0.78, 1.0, maxf(absf(dx), absf(dy)))
			var stain := 1.0 - smoothstep(0.28, 0.98, r + grain * 0.38)
			var strands := noise.get_noise_2d(x * 2.0, y * 0.08)
			var drip := smoothstep(-0.5, 0.4, strands - v * 0.45) * (1.0 - absf(dx))
			var burn := 1.0 - smoothstep(0.08, 0.96, r + grain * r * 0.42)
			var line := minf(absf(dx - branch), absf(dx + dy * 0.8 - branch * 0.4))
			var crack := 1.0 - smoothstep(0.003, 0.025, line)
			images[0].set_pixel(x, y, Color(1, 1, 1, edge * stain * (0.68 + grain * 0.3)))
			images[1].set_pixel(x, y, Color(1, 1, 1, edge * drip))
			images[2].set_pixel(x, y, Color(1, 1, 1, edge * burn))
			images[3].set_pixel(x, y, Color(1, 1, 1, edge * crack))
	for i in MASKS.size():
		images[i].generate_mipmaps()
		_procedural[MASKS[i]] = ImageTexture.create_from_image(images[i])


static func self_test() -> bool:
	for kind in MASKS:
		var texture := _mask(kind)
		if texture == null or texture.get_width() != PIXELS or texture.get_height() != PIXELS:
			return false
	return true
