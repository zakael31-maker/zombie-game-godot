extends Node2D

# Keep the active room outside the outdoor camera bounds.
const ORIGIN := Vector2(320, 3700)
const BORDER := 24.0

var profile: Dictionary
var room_size: Vector2

func configure(building: Dictionary) -> void:
	profile = building
	room_size = profile.room

func entry() -> Vector2:
	return exit_point() - Vector2(0, 40)

func exit_point() -> Vector2:
	return Vector2(profile.door, room_size.y - 47.0)

func bed_point() -> Vector2:
	var bed: Rect2 = profile.bed
	return Vector2(bed.get_center().x, bed.end.y + 23.0)

func inner_bounds() -> Rect2:
	return Rect2(Vector2(BORDER, 48), room_size - Vector2(BORDER * 2, 48 + BORDER))

func _ready() -> void:
	position = ORIGIN
	add_wall(Rect2(0, 0, room_size.x, 48))
	add_wall(Rect2(0, room_size.y - BORDER, room_size.x, BORDER))
	add_wall(Rect2(0, 48, BORDER, room_size.y - 48))
	add_wall(Rect2(room_size.x - BORDER, 48, BORDER, room_size.y - 48))
	add_wall(profile.bed)
	for item: Array in profile.furniture:
		add_wall(item[1])

func add_wall(area: Rect2) -> void:
	var wall := StaticBody2D.new()
	wall.position = area.get_center()
	var collider := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = area.size
	collider.shape = box
	wall.add_child(collider)
	add_child(wall)

func _draw() -> void:
	var floor: Color = profile.floor
	var wall: Color = profile.wall
	var cloth: Color = profile.cloth
	draw_rect(Rect2(Vector2.ZERO, room_size), wall.darkened(0.28))
	draw_rect(Rect2(10, 9, room_size.x - 20, 43), wall)
	draw_rect(Rect2(14, 44, room_size.x - 28, 5), wall.lightened(0.18))
	draw_rect(inner_bounds(), floor)
	draw_floor(floor)
	var rug: Rect2 = profile.rug
	draw_rect(rug, cloth.darkened(0.12))
	draw_rect(rug.grow(-7), cloth.lightened(0.28), false, 2)
	draw_rect(rug.grow(-13), cloth.darkened(0.19), false, 1)
	for y in [rug.position.y + 16, rug.end.y - 16]:
		for x in range(int(rug.position.x + 17), int(rug.end.x - 12), 14):
			draw_rect(Rect2(x, y, 4, 4), cloth.lightened(0.40))
	for item: Array in profile.furniture:
		draw_furniture(item[0], item[1])
	var bed: Rect2 = profile.bed
	draw_rect(bed, Color("#4a3434"))
	draw_rect(bed.grow(-5), cloth)
	draw_rect(Rect2(bed.position + Vector2(12, 10), Vector2(bed.size.x - 24, 23)), Color("#ddc8aa"))
	draw_rect(Rect2(bed.position + Vector2(6, 47), Vector2(bed.size.x - 12, 5)), cloth.lightened(0.28))
	var door := exit_point()
	draw_rect(Rect2(door.x - 33, room_size.y - 35, 66, 28), Color("#a68361"))
	draw_rect(Rect2(door.x - 28, room_size.y - 34, 56, 5), Color("#d2a87c"))

func draw_floor(floor: Color) -> void:
	var step := 12 if profile.planks else 24
	var stride := 124 if profile.planks else 48
	for row in range(48, int(room_size.y - BORDER), step):
		draw_line(Vector2(BORDER, row), Vector2(room_size.x - BORDER, row), floor.darkened(0.18), 1)
		var stager := stride / 2 if ((row - 48) / step) % 2 == 0 else 0
		for column in range(int(BORDER) + stride - stager, int(room_size.x - BORDER), stride):
			draw_line(Vector2(column, row), Vector2(column, minf(room_size.y - BORDER, row + step)), floor.darkened(0.18), 1)

func draw_furniture(kind: StringName, area: Rect2) -> void:
	var timber := Color("#5f453b")
	var rim := Color("#ac805b")
	draw_rect(Rect2(area.position + Vector2(3, 5), area.size), Color("#251f2855"))
	if kind == &"hearth":
		draw_rect(area, Color("#555051"))
		draw_rect(area.grow(-8), Color("#373136"))
		var center := area.get_center()
		draw_colored_polygon(PackedVector2Array([center + Vector2(-18, 15), center + Vector2(-11, -9), center + Vector2(1, -20),
			center + Vector2(5, -3), center + Vector2(15, -12), center + Vector2(22, 15)]), Color("#d98753"))
		draw_circle(center + Vector2(4, 9), 10, Color("#eac075"))
		return
	draw_rect(area, timber)
	draw_rect(area.grow(-5), rim.darkened(0.22))
	draw_rect(Rect2(area.position + Vector2(5, 4), Vector2(area.size.x - 10, 4)), rim)
	match kind:
		&"shelf", &"herbs", &"rack":
			for y in [20, int(area.size.y) - 17]:
				draw_rect(Rect2(area.position + Vector2(5, y + 8), Vector2(area.size.x - 10, 4)), timber.darkened(0.2))
				for x in range(12, int(area.size.x) - 12, 16):
					var tone := Color("#859671") if kind == &"herbs" else Color("#ac9982")
					draw_rect(Rect2(area.position + Vector2(x, y - 7), Vector2(8, 14)), tone.darkened((x % 3) * 0.12))
					draw_rect(Rect2(area.position + Vector2(x + 1, y - 7), Vector2(6, 3)), tone.lightened(0.27))
		&"table", &"counter":
			var center := area.get_center()
			draw_circle(center + Vector2(-16, 3), 9, Color("#c4a480"))
			draw_circle(center + Vector2(-16, 3), 5, Color("#816651"))
			draw_rect(Rect2(center + Vector2(9, -7), Vector2(12, 15)), Color("#787e70"))
			draw_rect(Rect2(center + Vector2(11, -5), Vector2(8, 4)), Color("#a9a692"))
