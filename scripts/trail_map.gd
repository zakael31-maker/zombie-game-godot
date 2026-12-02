extends Node2D

const GROUND := preload("res://art/terrain/fernwood/ground.png")
const EDGE_SHADER := preload("res://art/terrain/fernwood/edges.gdshader")
const PROPS := preload("res://art/terrain/fernwood/props.png")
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
	decorate_fernwood()
	for column in 5:
		var region := AtlasTexture.new()
		region.atlas = PROPS
		region.region = Rect2(Vector2(column * PROP_SIZE.x, 0), PROP_SIZE)
		region.filter_clip = true
		prop_textures.append(region)
	place_props()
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
		var tile := Vector2i(index, 0)
		atlas.create_tile(tile)
		for area in Regions.AREAS.size():
			var variant := atlas.create_alternative_tile(tile)
			atlas.get_tile_data(tile, variant).modulate = Regions.AREAS[area][3]
	var source := tiles.add_source(atlas)
	ground.tile_set = tiles
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var grid := Vector2i(BOUNDS.size) / TILE_SIZE
	for y in grid.y:
		var water_start := -1
		for x in range(grid.x + 1):
			var cell := Vector2i(x, y)
			var point := ground.map_to_local(cell)
			var water := x < grid.x and Regions.is_water(point)
			var water_grid := water and point.distance_squared_to(Regions.POND) >= Regions.POND_RADIUS * Regions.POND_RADIUS
			if water_grid and water_start == -1:
				water_start = x
			elif not water_grid and water_start != -1:
				var width := (x - water_start) * TILE_SIZE.x
				var edge := Vector2(water_start, y) * Vector2(TILE_SIZE)
				add_box(edge + Vector2(width * 0.5, TILE_SIZE.y * 0.5), Vector2(width, TILE_SIZE.y), true)
				water_start = -1
			if x == grid.x:
				break
			var tile := rng.randi_range(0, 3)
			if water:
				tile = rng.randi_range(6, 7)
			elif near_road(point, 43):
				tile = rng.randi_range(4, 5)
			ground.set_cell(cell, source, Vector2i(tile, 0), Regions.area_index(point) + 1)

func decorate_fernwood() -> void:
	var surface := ShaderMaterial.new()
	surface.shader = EDGE_SHADER
	surface.set_shader_parameter("ground_atlas", GROUND)
	surface.set_shader_parameter("pond", Regions.POND)
	surface.set_shader_parameter("pond_radius", Regions.POND_RADIUS)
	var segments := PackedVector4Array()
	for road: int in range(2):
		var limit := 4 if road == 0 else 2
		for index in limit:
			var start: Vector2 = Regions.ROADS[road][index]
			var finish: Vector2 = Regions.ROADS[road][index + 1]
			segments.append(Vector4(start.x, start.y, finish.x, finish.y))
	surface.set_shader_parameter("road_segments", segments)
	ground.material = surface
	var pond := CircleShape2D.new()
	pond.radius = Regions.POND_RADIUS
	add_obstacle(Regions.POND, pond, true)

func place_props() -> void:
	for point: Vector2 in Regions.HOUSES:
		add_prop(4, point)
		add_box(point - Vector2(0, 22), Vector2(102, 52))
	for point in [Vector2(674, 794), Vector2(698, 711), Vector2(735, 672), Vector2(831, 890), Vector2(893, 825)]:
		add_prop(2, point)
	for point in [Vector2(708, 864), Vector2(873, 714), Vector2(903, 793)]:
		add_prop(3, point)
	var rng := RandomNumberGenerator.new()
	rng.seed = 703
	var solid_positions: Array[Vector2] = []
	for attempt in 900:
		var point := Vector2(rng.randi_range(40, int(BOUNDS.end.x) - 40), rng.randi_range(80, int(BOUNDS.end.y) - 40))
		if Regions.is_water(point) or near_road(point, 64):
			continue
		var kind := rng.randi_range(0, 3)
		if Regions.MEADOW.has_point(point):
			kind = rng.randi_range(1, 3)
		elif Regions.HILLS.has_point(point) and rng.randf() < 0.5:
			kind = 1
		if Regions.VILLAGE.has_point(point) and kind != 2:
			continue
		if Regions.HOUSES.any(func(house: Vector2) -> bool: return house.distance_to(point) < 75):
			continue
		if Regions.HABITATS.any(func(entry: Array) -> bool: return Vector2(entry[1]).distance_to(point) < 44):
			continue
		if solid_positions.any(func(other: Vector2) -> bool: return other.distance_to(point) < 54):
			continue
		add_prop(kind, point)
		if kind == 0 or kind == 1:
			solid_positions.append(point)
			var circle := CircleShape2D.new()
			circle.radius = 15.0 if kind == 0 else 18.0
			add_obstacle(point - Vector2(0, 4), circle, kind == 0)

func near_road(point: Vector2, distance: float) -> bool:
	for road: Array in Regions.ROADS:
		for i in range(1, road.size()):
			var nearest := Geometry2D.get_closest_point_to_segment(point, road[i - 1], road[i])
			if nearest.distance_squared_to(point) < distance * distance:
				return true
	return false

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
