extends Node2D

const BOUNDS := Rect2(0, 0, 1920, 1120)
const SPAWN := Vector2(470, 555)
const POND := Vector2(786, 785)
const PATH := [
	Vector2(-40, 565), Vector2(470, 555), Vector2(720, 494),
	Vector2(980, 542), Vector2(1260, 615), Vector2(1490, 537), Vector2(1960, 558),
]
const HOUSES := [
	Rect2(1320, 351, 120, 85), Rect2(1530, 359, 122, 90), Rect2(1420, 709, 116, 86),
]
var trees: Array[Vector2] = []

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 703
	for attempt in 180:
		var point := Vector2(rng.randf_range(28, BOUNDS.size.x - 28), rng.randf_range(58, BOUNDS.size.y - 30))
		if point.x > 1190 and point.y > 290 and point.y < 855:
			continue
		if point.distance_to(POND) < 160 or near_path(point, 85):
			continue
		if trees.any(func(other: Vector2) -> bool: return other.distance_to(point) < 64):
			continue
		trees.append(point)
		add_obstacle(point, Vector2(0, 0), 18.0)
	for house in HOUSES:
		add_obstacle(house.get_center(), house.size)
	add_obstacle(POND, Vector2.ZERO, 105.0)
	var w := BOUNDS.size.x
	var h := BOUNDS.size.y
	add_obstacle(Vector2(-20, h / 2), Vector2(40, h + 80))
	add_obstacle(Vector2(w + 20, h / 2), Vector2(40, h + 80))
	add_obstacle(Vector2(w / 2, -20), Vector2(w, 40))
	add_obstacle(Vector2(w / 2, h + 20), Vector2(w, 40))
	queue_redraw()

func near_path(point: Vector2, distance: float) -> bool:
	for i in range(1, PATH.size()):
		var nearest := Geometry2D.get_closest_point_to_segment(point, PATH[i - 1], PATH[i])
		if nearest.distance_to(point) < distance:
			return true
	return false

func add_obstacle(at: Vector2, dimensions: Vector2, radius := 0.0) -> void:
	var body := StaticBody2D.new()
	body.position = at
	var collider := CollisionShape2D.new()
	if radius > 0.0:
		var circle := CircleShape2D.new()
		circle.radius = radius
		collider.shape = circle
	else:
		var rectangle := RectangleShape2D.new()
		rectangle.size = dimensions
		collider.shape = rectangle
	body.add_child(collider)
	add_child(body)

func _draw() -> void:
	draw_rect(BOUNDS, Color("#7fa875"))
	draw_rect(Rect2(1190, 290, 730, 565), Color("#92b97c"))
	draw_polyline(PackedVector2Array(PATH), Color("#6f9569"), 105, true)
	draw_polyline(PackedVector2Array(PATH), Color("#d9bf8e"), 80, true)
	draw_polyline(PackedVector2Array(PATH), Color("#e6cfa1"), 65, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in 850:
		var point := Vector2(rng.randf_range(0, BOUNDS.size.x), rng.randf_range(0, BOUNDS.size.y))
		if not near_path(point, 50):
			draw_line(point, point + Vector2(3, -4), Color("#527e5980"), 2, true)
			if i % 7 == 0:
				draw_circle(point + Vector2(3, -5), 2, Color("#ffdda3"), true, -1, true)
	draw_circle(POND, 116, Color("#b1bb83"), true, -1, true)
	draw_circle(POND, 105, Color("#538f92"), true, -1, true)
	draw_circle(POND + Vector2(-5, -6), 91, Color("#73b1ae"), true, -1, true)
	for i in 7:
		var start := POND + Vector2(-60 + (i % 3) * 38, -46 + i * 14)
		draw_line(start, start + Vector2(24, 0), Color("#aed6c4"), 2, true)
	for point in trees:
		draw_circle(point + Vector2(8, 5), 24, Color("#486e5680"), true, -1, true)
		draw_line(point, point - Vector2(0, 29), Color("#795746"), 9, true)
		draw_circle(point - Vector2(0, 29), 27, Color("#356e5b"), true, -1, true)
		draw_circle(point - Vector2(7, 38), 20, Color("#538b64"), true, -1, true)
		draw_circle(point - Vector2(14, 45), 9, Color("#72a574"), true, -1, true)
	for house in HOUSES:
		draw_rect(house, Color("#f1d39b"))
		var roof := PackedVector2Array([house.position + Vector2(-10, 30), house.position + Vector2(house.size.x * 0.5, -29), house.position + Vector2(house.size.x + 10, 30)])
		draw_colored_polygon(roof, Color("#a45f55"))
		draw_polyline(roof, Color("#774c49"), 4, true)
		draw_rect(Rect2(house.position + Vector2(53, 53), Vector2(23, 32)), Color("#795c51"))
		draw_rect(Rect2(house.position + Vector2(16, 43), Vector2(22, 20)), Color("#619391"))
		draw_rect(Rect2(house.position + Vector2(90, 43), Vector2(18, 20)), Color("#619391"))
