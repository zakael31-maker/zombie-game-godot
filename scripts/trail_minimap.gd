extends Control

const Map = preload("res://scripts/trail_map.gd")
var player: Node2D

func _process(_delta: float) -> void:
	queue_redraw()

func project_point(point: Vector2, map_rect: Rect2) -> Vector2:
	return map_rect.position + (point / Map.BOUNDS.size) * map_rect.size

func _draw() -> void:
	if not is_instance_valid(player):
		return
	var area := Rect2(Vector2(8, 7), size - Vector2(16, 14))
	draw_rect(area, Color("#355849"))
	draw_rect(Rect2(project_point(Vector2(1190, 290), area), Vector2(730, 565) / Map.BOUNDS.size * area.size), Color("#526550"))
	var path := PackedVector2Array()
	for point: Vector2 in Map.PATH:
		path.append(project_point(point.clamp(Vector2.ZERO, Map.BOUNDS.size), area))
	draw_polyline(path, Color("#ba9d72"), 2, true)
	draw_circle(project_point(Map.POND, area), 5, Color("#729d90"), true, -1, true)
	for house: Vector2 in Map.HOUSES:
		draw_rect(Rect2(project_point(house, area) - Vector2(2, 2), Vector2(5, 4)), Color("#bc8783"))
	var marker := project_point(player.position, area)
	draw_circle(marker, 5, Color("#132823"), true, -1, true)
	draw_circle(marker, 3, Color("#f4e0a1"), true, -1, true)
