extends Node2D

const GROUND := preload("res://art/terrain/fernwood/ground.png")
const PROPS := preload("res://art/terrain/fernwood/props.png")
const BOUNDS := Rect2(0, 0, 1920, 1120)
const SPAWN := Vector2(470, 555)
const POND := Vector2(786, 785)
const TILE_SIZE := Vector2i(32, 32)
const PROP_SIZE := Vector2i(128, 128)
const PROP_FOOT := Vector2(64, 108)
const PATH := [
	Vector2(-40, 565), Vector2(470, 555), Vector2(720, 494),
	Vector2(980, 542), Vector2(1260, 615), Vector2(1490, 537), Vector2(1960, 558),
]
const HOUSES := [Vector2(1380, 436), Vector2(1591, 449), Vector2(1478, 795)]

@onready var ground: TileMapLayer = $Ground
@onready var props: Node2D = $Props
@onready var obstacles: Node2D = $Obstacles

func _ready() -> void:
	build_ground()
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
		atlas.create_tile(Vector2i(index, 0))
	var source := tiles.add_source(atlas)
	ground.tile_set = tiles
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var grid := Vector2i(BOUNDS.size) / TILE_SIZE
	for y in grid.y:
		var water_start := -1
		var water_end := -1
		for x in grid.x:
			var cell := Vector2i(x, y)
			var point := ground.map_to_local(cell)
			var tile := rng.randi_range(0, 3)
			if near_path(point, 43):
				tile = rng.randi_range(4, 5)
			elif point.distance_to(POND) < 105.0:
				tile = rng.randi_range(6, 7)
				if water_start == -1:
					water_start = x
				water_end = x
			ground.set_cell(cell, source, Vector2i(tile, 0))
		if water_start != -1:
			var water_width := (water_end - water_start + 1) * TILE_SIZE.x
			var edge := Vector2(water_start, y) * Vector2(TILE_SIZE)
			add_box(edge + Vector2(water_width * 0.5, TILE_SIZE.y * 0.5), Vector2(water_width, TILE_SIZE.y))

func place_props() -> void:
	for point: Vector2 in HOUSES:
		add_prop(4, point)
		add_box(point - Vector2(0, 22), Vector2(102, 52))
	var rng := RandomNumberGenerator.new()
	rng.seed = 703
	var solid_positions: Array[Vector2] = []
	for attempt in 255:
		var point := Vector2(rng.randi_range(38, 1882), rng.randi_range(80, 1080))
		if point.distance_to(POND) < 150 or near_path(point, 65):
			continue
		var village := point.x > 1190 and point.y > 290 and point.y < 855
		var kind := rng.randi_range(0, 3)
		if village and kind != 2:
			continue
		if HOUSES.any(func(house: Vector2) -> bool: return house.distance_to(point) < 75):
			continue
		if solid_positions.any(func(other: Vector2) -> bool: return other.distance_to(point) < 54):
			continue
		add_prop(kind, point)
		if kind == 0 or kind == 1:
			solid_positions.append(point)
			var circle := CircleShape2D.new()
			circle.radius = 15.0 if kind == 0 else 18.0
			add_obstacle(point - Vector2(0, 4), circle)

func near_path(point: Vector2, distance: float) -> bool:
	for i in range(1, PATH.size()):
		var nearest := Geometry2D.get_closest_point_to_segment(point, PATH[i - 1], PATH[i])
		if nearest.distance_to(point) < distance:
			return true
	return false

func add_prop(column: int, at: Vector2) -> void:
	var region := AtlasTexture.new()
	region.atlas = PROPS
	region.region = Rect2(Vector2(column * PROP_SIZE.x, 0), PROP_SIZE)
	region.filter_clip = true
	var prop := Sprite2D.new()
	prop.texture = region
	prop.position = at
	prop.centered = false
	prop.offset = -PROP_FOOT
	props.add_child(prop)

func add_box(at: Vector2, dimensions: Vector2) -> void:
	var shape := RectangleShape2D.new()
	shape.size = dimensions
	add_obstacle(at, shape)

func add_obstacle(at: Vector2, shape: Shape2D) -> void:
	var body := StaticBody2D.new()
	body.position = at
	var collider := CollisionShape2D.new()
	collider.shape = shape
	body.add_child(collider)
	obstacles.add_child(body)
