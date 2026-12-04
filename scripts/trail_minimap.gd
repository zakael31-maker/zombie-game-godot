extends Control

const Buildings = preload("res://scripts/buildings.gd")
const Regions = preload("res://scripts/world_regions.gd")
const Log = preload("res://scripts/travel_log.gd")
const WATER := Color("#729d90")
var player: Node2D
var explored := PackedByteArray():
	set(value):
		explored = value
		terrain.queue_redraw()
var clip := Control.new()
var terrain := Control.new()
var marker := Control.new()
var sector := Rect2()
var location := Vector2.ZERO

func _ready() -> void:
	add_child(clip)
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.clip_contents = true
	clip.add_child(terrain)
	terrain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	terrain.draw.connect(draw_sector)
	clip.add_child(marker)
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.draw.connect(draw_marker)
	resized.connect(resize_map)
	resize_map()

func resize_map() -> void:
	clip.position = Vector2(8, 7)
	clip.size = (size - Vector2(16, 14)).max(Vector2.ZERO)
	terrain.size = clip.size
	terrain.queue_redraw()

func _process(_delta: float) -> void:
	if not is_instance_valid(player):
		return
	location = player.save_position() if player.inside else player.position
	var next_sector := Regions.sector_at(location)
	if next_sector != sector:
		sector = next_sector
		terrain.queue_redraw()
	marker.queue_redraw()

func project_point(point: Vector2) -> Vector2:
	return (point - sector.position) / sector.size * terrain.size

func draw_sector() -> void:
	if not sector.has_area():
		return
	terrain.draw_rect(Rect2(Vector2.ZERO, terrain.size), Color("#355849"))
	for entry: Array in Regions.AREAS:
		var bounds: Rect2 = entry[1]
		var shown := bounds.intersection(sector)
		if shown.has_area():
			terrain.draw_rect(Rect2(project_point(shown.position), shown.size / sector.size * terrain.size), entry[2])
	for road: Array in Regions.ROADS:
		var path := PackedVector2Array()
		for point: Vector2 in road:
			path.append(project_point(point))
		terrain.draw_polyline(path, Color("#ba9d72"), 2, true)
	for pond: Array in Regions.PONDS:
		var radius: Vector2 = Vector2(pond[1]) / sector.size * terrain.size
		var center := project_point(pond[0])
		var outline := PackedVector2Array()
		for vertex in 24:
			outline.append(center + Vector2.from_angle(vertex * TAU / 24.0) * radius)
		terrain.draw_colored_polygon(outline, WATER)
	var roof_colors := [Color("#a7a66e"), Color("#df9a7f"), Color("#81b6a4"), Color("#a1acc7")]
	for site: Dictionary in Buildings.SITES:
		if not sector.has_point(site.at):
			continue
		var profile: Dictionary = Buildings.TYPES[site.type]
		var side := 4.0 if site.type == &"inn" else 3.0
		terrain.draw_rect(Rect2(project_point(site.at) - Vector2.ONE * side * 0.5, Vector2.ONE * side), roof_colors[profile.column])
	var first := Vector2i((sector.position / Log.CELL).floor())
	var end := Vector2i((sector.end / Log.CELL).ceil())
	for y in range(first.y, end.y):
		for x in range(first.x, end.x):
			var index := y * Log.GRID.x + x
			if index >= explored.size() or explored[index] != 0:
				continue
			var start := project_point(Vector2(x, y) * Log.CELL)
			var finish := project_point(Vector2(x + 1, y + 1) * Log.CELL)
			terrain.draw_rect(Rect2(start, finish - start), Color("#172724b0"))

	for gate: Vector2 in Regions.JUNGLE_GATES:
		if not sector.grow(1.0).has_point(gate):
			continue
		var cell := Vector2i((gate / Log.CELL).floor())
		var index := cell.y * Log.GRID.x + cell.x
		if index >= explored.size() or explored[index] == 0:
			continue
		var point := project_point(gate).clamp(Vector2(5, 5), terrain.size - Vector2(5, 5))
		terrain.draw_colored_polygon(PackedVector2Array([
			point + Vector2(0, -4), point + Vector2(4, 0),
			point + Vector2(0, 4), point + Vector2(-4, 0),
		]), Color("#182c25"))
		terrain.draw_colored_polygon(PackedVector2Array([
			point + Vector2(0, -2.5), point + Vector2(2.5, 0),
			point + Vector2(0, 2.5), point + Vector2(-2.5, 0),
		]), Color("#f0c886"))

func draw_marker() -> void:
	if not sector.has_area():
		return
	var point := project_point(location).clamp(Vector2(3, 3), terrain.size - Vector2(3, 3))
	marker.draw_circle(point, 4, Color("#132823"), true, -1, true)
	marker.draw_circle(point, 2.5, Color("#f4e0a1"), true, -1, true)
