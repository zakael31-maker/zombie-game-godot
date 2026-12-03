extends RefCounted

const Regions = preload("res://scripts/world_regions.gd")
const CELL := 8
const ROAD_LIMIT := 72.0
const WATER_INSIDE := 40.0
const WATER_OUTSIDE := 24.0

static var cached: ImageTexture

static func texture() -> ImageTexture:
	if cached:
		return cached
	var size := Vector2i(Regions.BOUNDS.size) / CELL
	var channels := PackedByteArray()
	channels.resize(size.x * size.y * 2)
	channels.fill(255)
	for trail: Array in Regions.ROADS:
		for index in range(1, trail.size()):
			var start: Vector2 = trail[index - 1]
			var finish: Vector2 = trail[index]
			var origin := start.min(finish)
			var segment := Rect2(origin, start.max(finish) - origin).grow(ROAD_LIMIT)
			var samples := sample_rect(segment, size)
			for y in range(samples.position.y, samples.end.y):
				for x in range(samples.position.x, samples.end.x):
					var point := Vector2(x + 0.5, y + 0.5) * CELL
					var closest := Geometry2D.get_closest_point_to_segment(point, start, finish)
					var intensity := roundi(clampf(point.distance_to(closest) / ROAD_LIMIT, 0.0, 1.0) * 255.0)
					var offset := (y * size.x + x) * 2
					channels[offset] = mini(channels[offset], intensity)
	for pond: Array in Regions.PONDS:
		var center: Vector2 = pond[0]
		var radii: Vector2 = pond[1]
		var edge := radii * (1.0 + WATER_OUTSIDE / minf(radii.x, radii.y))
		var samples := sample_rect(Rect2(center - edge, edge * 2), size)
		for y in range(samples.position.y, samples.end.y):
			for x in range(samples.position.x, samples.end.x):
				var point := Vector2(x + 0.5, y + 0.5) * CELL
				var distance := (((point - center) / radii).length() - 1.0) * minf(radii.x, radii.y)
				var intensity := roundi(clampf((distance + WATER_INSIDE) / (WATER_OUTSIDE + WATER_INSIDE), 0.0, 1.0) * 255.0)
				var offset := (y * size.x + x) * 2 + 1
				channels[offset] = mini(channels[offset], intensity)
	cached = ImageTexture.create_from_image(Image.create_from_data(size.x, size.y, false, Image.FORMAT_RG8, channels))
	return cached

static func sample_rect(box: Rect2, dimensions: Vector2i) -> Rect2i:
	var start := Vector2i((box.position / CELL).floor()).max(Vector2i.ZERO)
	var end := Vector2i((box.end / CELL).ceil()).min(dimensions)
	return Rect2i(start, end - start)
