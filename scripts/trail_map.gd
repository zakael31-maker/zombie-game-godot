extends Node2D

const GROUND := preload("res://art/terrain/fernwood/ground.png")
const EDGE_SHADER := preload("res://art/terrain/fernwood/edges.gdshader")
const Buildings = preload("res://scripts/buildings.gd")
const HOUSES_ART := preload("res://art/terrain/fernwood/buildings.png")
const BUILDING_CELL := 256
const BUILDING_ART_WIDTHS := [224.0, 224.0, 224.0, 140.0]
const PROPS := preload("res://art/terrain/fernwood/props.png")
const Landmark = preload("res://scripts/trail_landmark.gd")
const Coverage = preload("res://scripts/terrain_coverage.gd")
const Regions = preload("res://scripts/world_regions.gd")
const BOUNDS := Regions.BOUNDS
const SPAWN := Regions.SPAWN
const TILE_SIZE := Vector2i(32, 32)
const PROP_SIZE := Vector2i(128, 128)
const PROP_FOOT := Vector2(64, 108)

var prop_textures: Array[AtlasTexture] = []

@onready var ground: TileMapLayer = $Ground
@onready var props: Node2D = $Props
@onready var obstacles: Node2D = $Obstacles

func _ready() -> void:
	build_ground()
	decorate_terrain()
	for column in 4:
		var region := AtlasTexture.new()
		region.atlas = PROPS
		region.region = Rect2(Vector2(column * PROP_SIZE.x, 0), PROP_SIZE)
		region.filter_clip = true
		prop_textures.append(region)
	place_props()
	for point: Vector2 in Regions.LANTERNS:
		add_landmark(point, false)
	for sign_data: Array in Regions.SIGNPOSTS:
		add_landmark(sign_data[0], true)
	var w := BOUNDS.size.x
	var h := BOUNDS.size.y
	add_box(Vector2(-20, h / 2), Vector2(40, h + 80))
	add_box(Vector2(w + 20, h / 2), Vector2(40, h + 80))
	add_box(Vector2(w / 2, -20), Vector2(w, 40))
	add_box(Vector2(w / 2, h + 20), Vector2(w, 40))

func build_ground() -> void:
	var tiles := TileSet.new()
	tiles.tile_size = TILE_SIZE
	var atlas := TileSetAtlasSource.new()
	atlas.texture = GROUND
	atlas.texture_region_size = TILE_SIZE
	for index in 8:
		atlas.create_tile(Vector2i(index, 0))
	var source := tiles.add_source(atlas)
	ground.tile_set = tiles
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var grid := Vector2i(BOUNDS.size) / TILE_SIZE
	for y in grid.y:
		for x in grid.x:
			var cell := Vector2i(x, y)
			var point := ground.map_to_local(cell)
			var tile := rng.randi_range(0, 3)
			if Regions.is_water(point):
				tile = rng.randi_range(6, 7)
			elif near_road(point, 43):
				tile = rng.randi_range(4, 5)
			ground.set_cell(cell, source, Vector2i(tile, 0))

func decorate_terrain() -> void:
	var surface := ShaderMaterial.new()
	surface.shader = EDGE_SHADER
	surface.set_shader_parameter("ground_atlas", GROUND)
	surface.set_shader_parameter("coverage", Coverage.texture())
	surface.set_shader_parameter("world_size", BOUNDS.size)
	var districts := PackedVector4Array()
	var tints := PackedVector3Array()
	for entry: Array in Regions.AREAS:
		var area: Rect2 = entry[1]
		var tint: Color = entry[3]
		districts.append(Vector4(area.position.x, area.position.y, area.end.x, area.end.y))
		tints.append(Vector3(tint.r, tint.g, tint.b))
	surface.set_shader_parameter("districts", districts)
	surface.set_shader_parameter("district_tints", tints)
	ground.material = surface
	for bed: Array in Regions.PONDS:
		var radii: Vector2 = bed[1]
		if is_equal_approx(radii.x, radii.y):
			var circle := CircleShape2D.new()
			circle.radius = radii.x
			add_obstacle(bed[0], circle, true)
		else:
			var border := PackedVector2Array()
			for vertex in 64:
				border.append(Vector2.from_angle(vertex * TAU / 64.0) * radii)
			var ellipse := ConvexPolygonShape2D.new()
			ellipse.points = border
			add_obstacle(bed[0], ellipse, true)

func place_props() -> void:
	for site: Dictionary in Buildings.SITES:
		add_building(site)
	for point in [Vector2(674, 794), Vector2(698, 711), Vector2(735, 672), Vector2(831, 890), Vector2(893, 825)]:
		add_prop(2, point)
	for point in [Vector2(708, 864), Vector2(873, 714), Vector2(903, 793)]:
		add_prop(3, point)
	populate_props(Regions.ORIGINAL_BOUNDS, 900, 703, true)
	populate_props(Regions.PLATEAU, 220, 704)
	populate_props(Regions.LAKESHORE, 220, 705)
	populate_props(Regions.FIELDS, 350, 706)

func populate_props(area: Rect2, attempts: int, seed_value: int, original := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var solid_positions: Array[Vector2] = []
	for attempt in attempts:
		var point := Vector2(rng.randi_range(int(area.position.x) + 40, int(area.end.x) - 40), rng.randi_range(int(area.position.y) + 80, int(area.end.y) - 40))
		if Regions.is_water(point) or near_road(point, 64, Regions.ORIGINAL_ROADS if original else Regions.ROADS):
			continue
		var kind := rng.randi_range(0, 3)
		if Regions.MEADOW.has_point(point) or area == Regions.FIELDS:
			kind = rng.randi_range(1, 3)
		elif (Regions.HILLS.has_point(point) or area == Regions.PLATEAU) and rng.randf() < 0.5:
			kind = 1
		if Regions.VILLAGE.has_point(point) and kind != 2:
			continue
		if Buildings.SITES.any(func(site: Dictionary) -> bool: return Vector2(site.at).distance_to(point) < 88):
			continue
		if Regions.HABITATS.any(func(entry: Array) -> bool: return Vector2(entry[1]).distance_to(point) < 44):
			continue
		if solid_positions.any(func(other: Vector2) -> bool: return other.distance_to(point) < 54):
			continue
		if kind == 0 or kind == 1:
			solid_positions.append(point)
		if original and near_road(point, 64, Regions.NEW_ROADS):
			continue
		add_prop(kind, point)
		if kind == 0 or kind == 1:
			var circle := CircleShape2D.new()
			circle.radius = 15.0 if kind == 0 else 18.0
			add_obstacle(point - Vector2(0, 4), circle, kind == 0)

func near_road(point: Vector2, distance: float, roads: Array = Regions.ROADS) -> bool:
	for road: Array in roads:
		for i in range(1, road.size()):
			var nearest := Geometry2D.get_closest_point_to_segment(point, road[i - 1], road[i])
			if nearest.distance_squared_to(point) < distance * distance:
				return true
	return false

func add_building(site: Dictionary) -> void:
	var profile: Dictionary = Buildings.TYPES[site.type]
	var texture := AtlasTexture.new()
	texture.atlas = HOUSES_ART
	texture.region = Rect2(profile.column * BUILDING_CELL, 0, BUILDING_CELL, BUILDING_CELL)
	texture.filter_clip = true
	var house := Sprite2D.new()
	house.texture = texture
	house.position = site.at
	house.centered = false
	house.offset = Vector2(-BUILDING_CELL * 0.5, -232)
	house.scale = Vector2.ONE * (profile.width / BUILDING_ART_WIDTHS[profile.column])
	props.add_child(house)
	var footprint: Vector2 = profile.footprint
	add_box(Vector2(site.at) - Vector2(0, footprint.y * 0.5 - 4.0), footprint)

func add_landmark(point: Vector2, is_sign: bool) -> void:
	var landmark := Landmark.new()
	landmark.position = point
	landmark.is_sign = is_sign
	props.add_child(landmark)

func add_prop(column: int, at: Vector2) -> void:
	var prop := Sprite2D.new()
	prop.texture = prop_textures[column]
	prop.position = at
	prop.centered = false
	prop.offset = -PROP_FOOT
	props.add_child(prop)

func add_box(at: Vector2, dimensions: Vector2, fly_over := false) -> void:
	var shape := RectangleShape2D.new()
	shape.size = dimensions
	add_obstacle(at, shape, fly_over)

func add_obstacle(at: Vector2, shape: Shape2D, fly_over := false) -> void:
	var body := StaticBody2D.new()
	body.position = at
	body.collision_layer = 4 if fly_over else 1
	var collider := CollisionShape2D.new()
	collider.shape = shape
	body.add_child(collider)
	obstacles.add_child(body)
