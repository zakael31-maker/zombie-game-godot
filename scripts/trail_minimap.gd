extends Control

const Buildings = preload("res://scripts/buildings.gd")
const Regions = preload("res://scripts/world_regions.gd")
const Log = preload("res://scripts/travel_log.gd")
var player: Node2D
var explored := PackedByteArray()

func _process(_delta: float) -> void:
	queue_redraw()

func project_point(point: Vector2, map_rect: Rect2) -> Vector2:
	return map_rect.position + (point / Regions.BOUNDS.size) * map_rect.size

func _draw() -> void:
	if not is_instance_valid(player):
		return
	var area := Rect2(Vector2(8, 7), size - Vector2(16, 14))
	draw_rect(area, Color("#355849"))
	for entry: Array in Regions.AREAS:
		var bounds: Rect2 = entry[1]
		draw_rect(Rect2(project_point(bounds.position, area), bounds.size / Regions.BOUNDS.size * area.size), entry[2])
	for road: Array in Regions.ROADS:
		var path := PackedVector2Array()
		for point: Vector2 in road:
			path.append(project_point(point, area))
		draw_polyline(path, Color("#ba9d72"), 2, true)
	for pond: Array in Regions.PONDS:
		var center := project_point(pond[0], area)
		var radius: Vector2 = Vector2(pond[1]) / Regions.BOUNDS.size * area.size
		draw_rect(Rect2(center - radius, radius * 2), Color("#729d90"))
	var roof_colors := [Color("#a7a66e"), Color("#df9a7f"), Color("#81b6a4"), Color("#a1acc7")]
	for site: Dictionary in Buildings.SITES:
		var profile: Dictionary = Buildings.TYPES[site.type]
		var side := 4.0 if site.type == &"inn" else 3.0
		draw_rect(Rect2(project_point(site.at, area) - Vector2.ONE * side * 0.5, Vector2.ONE * side), roof_colors[profile.column])
	for y in Log.GRID.y:
		for x in Log.GRID.x:
			var index := y * Log.GRID.x + x
			if index >= explored.size() or explored[index] != 0:
				continue
			var start := Vector2(x, y) * Log.CELL
			var end := (start + Vector2.ONE * Log.CELL).min(Regions.BOUNDS.size)
			var left_top := project_point(start, area)
			draw_rect(Rect2(left_top, project_point(end, area) - left_top), Color("#172724b0"))
	var marker := project_point(player.save_position() if player.inside else player.position, area)
	draw_circle(marker, 5, Color("#132823"), true, -1, true)
	draw_circle(marker, 3, Color("#f4e0a1"), true, -1, true)
