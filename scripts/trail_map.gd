extends Node2D

const GROUND := preload("res://art/terrain/fernwood/ground.png")
const EDGE_SHADER := preload("res://art/terrain/fernwood/edges.gdshader")
const Buildings = preload("res://scripts/buildings.gd")
const HOUSES_ART := preload("res://art/terrain/fernwood/buildings.png")
const BUILDING_CELL := 256
const BUILDING_ART_WIDTHS := [224.0, 224.0, 224.0, 140.0]
const PROPS := preload("res://art/terrain/fernwood/props.png")
const TREE_ART := preload("res://art/terrain/fernwood/trees.png")
const VARIETY_ART := preload("res://art/terrain/fernwood/scenery.png")
const TREE_CELL := 160
const VARIETY_CELL := 160
const VARIETY_FOOT := Vector2(80, 142)
const TREE_CHOICES := {
	&"woodland": [-1, 5, 5, 0, 1, 7],
	&"lakeside": [6, 6, 1, 1, 5, 0],
	&"field": [0, 0, 5, 1, 1],
	&"hills": [7, 7, 1, 5],
	&"snow": [2, 2, 2, 7, 7, 1],
	&"jungle": [4, 4, 4, 3, 6, 5],
	&"desert": [8, 8, 3],
}
const ROCK_CHOICES := {
	&"woodland": [0, 0, 1, -1], &"lakeside": [0, 1, 0],
	&"field": [0, 1, -1], &"hills": [1, 1, 0],
	&"snow": [3, 3, 1], &"jungle": [0, 0, 1], &"desert": [2, 2, 1],
}
const GROUND_CHOICES := {
	&"woodland": [4, 5, 7, 4, 5, -1], &"lakeside": [4, 4, 5, 6, -1],
	&"field": [6, 6, 5, 5, 4], &"hills": [6, 4, 7, -1],
	&"snow": [6, 6, 4, 7, -1], &"jungle": [4, 4, 5, 7], &"desert": [6, 6, -1],
}
const SIZES := [0.57, 0.67, 0.78, 0.87, 0.96, 1.08, 1.18]
const TREE_FOOT := Vector2(80, 144)
const Landmark = preload("res://scripts/trail_landmark.gd")
const Coverage = preload("res://scripts/terrain_coverage.gd")
const Regions = preload("res://scripts/world_regions.gd")
const BOUNDS := Regions.BOUNDS
const SPAWN := Regions.SPAWN
const TILE_SIZE := Vector2i(32, 32)
const PROP_SIZE := Vector2i(128, 128)
const PROP_FOOT := Vector2(64, 108)

var prop_textures: Array[AtlasTexture] = []
var tree_textures: Array[AtlasTexture] = []
var scenery_textures: Array[AtlasTexture] = []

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
	for column in 5:
		var region := AtlasTexture.new()
		region.atlas = TREE_ART
		region.region = Rect2(column * TREE_CELL, 0, TREE_CELL, TREE_CELL)
		region.filter_clip = true
		tree_textures.append(region)
	for row in 3:
		for column in 4:
			var region := AtlasTexture.new()
			region.atlas = VARIETY_ART
			region.region = Rect2(Vector2(column, row) * VARIETY_CELL, Vector2.ONE * VARIETY_CELL)
			region.filter_clip = true
			if row == 0:
				tree_textures.append(region)
			else:
				scenery_textures.append(region)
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
	# The surface shader selects tile variants and blends roads and water.
	for sector: Rect2 in Regions.SECTORS:
		var start := Vector2i(sector.position) / TILE_SIZE
		var end := Vector2i(sector.end) / TILE_SIZE
		for y in range(start.y, end.y):
			for x in range(start.x, end.x):
				ground.set_cell(Vector2i(x, y), source, Vector2i.ZERO)

func decorate_terrain() -> void:
	var surface := ShaderMaterial.new()
	surface.shader = EDGE_SHADER
	surface.set_shader_parameter("ground_atlas", GROUND)
	surface.set_shader_parameter("coverage", Coverage.texture())
	surface.set_shader_parameter("world_size", BOUNDS.size)
	var desert := Regions.DESERT_REGION
	var snow := Regions.SNOW_REGION
	var field := Regions.FIELD_REGION
	var jungle := Regions.JUNGLE_REGION
	surface.set_shader_parameter("desert_bounds", Vector4(desert.position.x, desert.position.y, desert.end.x, desert.end.y))
	surface.set_shader_parameter("snow_bounds", Vector4(snow.position.x, snow.position.y, snow.end.x, snow.end.y))
	surface.set_shader_parameter("field_bounds", Vector4(field.position.x, field.position.y, field.end.x, field.end.y))
	surface.set_shader_parameter("jungle_bounds", Vector4(jungle.position.x, jungle.position.y, jungle.end.x, jungle.end.y))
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
	populate_props(Regions.LAKE_REGION, 800, 707)
	populate_props(Regions.FIELD_REGION, 950, 708)
	populate_props(Regions.DESERT_REGION, 520, 709)
	populate_props(Regions.SNOW_REGION, 850, 710)
	populate_props(Regions.JUNGLE_REGION, 1420, 711)

func populate_props(area: Rect2, attempts: int, seed_value: int, original := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var solid_positions: Array[Vector2] = []
	var roads := Regions.ROADS
	if original:
		roads = Regions.ORIGINAL_ROADS
	elif Regions.HEARTLAND.encloses(area):
		roads = Regions.ORIGINAL_ROADS + Regions.NEW_ROADS
	elif area != Regions.JUNGLE_REGION:
		roads = Regions.ORIGINAL_ROADS + Regions.NEW_ROADS + Regions.REGIONAL_ROADS
	for attempt in attempts:
		var point := Vector2(rng.randi_range(int(area.position.x) + 40, int(area.end.x) - 40), rng.randi_range(int(area.position.y) + 80, int(area.end.y) - 40))
		if Regions.is_water(point) or near_road(point, 64, roads):
			continue
		var kind := rng.randi_range(0, 3)
		if Regions.MEADOW.has_point(point) or area in [Regions.FIELDS, Regions.FIELD_REGION]:
			kind = rng.randi_range(1, 3)
		elif (Regions.HILLS.has_point(point) or area == Regions.PLATEAU) and rng.randf() < 0.5:
			kind = 1
		if area == Regions.DESERT_REGION:
			kind = 1 if rng.randf() < 0.64 else 3
		elif area == Regions.JUNGLE_REGION and kind == 1:
			kind = 0 if rng.randf() < 0.68 else 3
		elif area == Regions.SNOW_REGION and kind == 2:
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
		if Regions.HEARTLAND.has_point(point) and near_road(point, 64, Regions.REGIONAL_ROADS if not original else Regions.NEW_ROADS + Regions.REGIONAL_ROADS):
			continue
		if area != Regions.JUNGLE_REGION and near_road(point, 64, Regions.JUNGLE_ROADS):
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

func scenery_region(at: Vector2) -> StringName:
	if Regions.DESERT_REGION.has_point(at):
		return &"desert"
	if Regions.SNOW_REGION.has_point(at):
		return &"snow"
	if Regions.JUNGLE_REGION.has_point(at):
		return &"jungle"
	if Regions.LAKE_REGION.has_point(at) or Regions.LAKESHORE.has_point(at):
		return &"lakeside"
	if Regions.FIELD_REGION.has_point(at) or Regions.FIELDS.has_point(at) or Regions.MEADOW.has_point(at):
		return &"field"
	if Regions.HILLS.has_point(at) or Regions.PLATEAU.has_point(at):
		return &"hills"
	return &"woodland"

func add_prop(column: int, at: Vector2) -> void:
	# Sample from the fixed anchor instead of consuming the placement RNG.
	var variation := hash(Vector2i(at))
	var region := scenery_region(at)
	var pick := posmod(variation, 17)
	var size: float = SIZES[posmod(variation >> 5, SIZES.size())]
	var facing := -1.0 if (variation & 1) != 0 else 1.0
	var is_tree := column == 0 or (column == 1 and region in [&"desert", &"field"] and pick < 4)
	if column == 0 and region == &"jungle" and pick >= 14:
		is_tree = false
	var options: Array = TREE_CHOICES[region] if is_tree else (ROCK_CHOICES[region] if column <= 1 else GROUND_CHOICES[region])
	var index: int = options[posmod(variation >> 13, options.size())]
	var art: Texture2D = prop_textures[column]
	var foot := PROP_FOOT
	if index >= 0 and is_tree:
		art = tree_textures[index]
		foot = TREE_FOOT if index < 5 else VARIETY_FOOT
		if region == &"jungle":
			size *= 1.12
	elif index >= 0:
		art = scenery_textures[index]
		foot = VARIETY_FOOT
	elif is_tree:
		art = prop_textures[0]
	var prop := add_scenery_sprite(art, at, foot, Vector2(facing * size, size))
	if not is_tree:
		var shade: float = [0.91, 0.96, 1.0, 1.04][posmod(variation >> 20, 4)]
		prop.self_modulate = Color(shade, shade, shade)
	if column >= 2 and pick < 5:
		var offset := Vector2(24.0 * facing, -8.0 if pick % 2 == 0 else 12.0)
		var companion := at + offset
		if not Regions.is_water(companion) and not near_road(companion, 38):
			var details: Array = GROUND_CHOICES[region]
			var detail: int = details[posmod(variation >> 22, details.size())]
			if detail >= 0:
				add_scenery_sprite(scenery_textures[detail], companion, VARIETY_FOOT, Vector2(-facing * 0.52, 0.52))

func add_scenery_sprite(art: Texture2D, at: Vector2, foot: Vector2, display_scale: Vector2) -> Sprite2D:
	var prop := Sprite2D.new()
	prop.texture = art
	prop.position = at
	prop.centered = false
	prop.offset = -foot
	prop.scale = display_scale
	props.add_child(prop)
	return prop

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
