extends Node2D

# Keep the active room outside the outdoor camera bounds.
const ORIGIN := Vector2(320, 6800)
const BORDER := 24.0
const FURNITURE := preload("res://art/terrain/interior/furniture.png")
const MATERIALS := preload("res://art/terrain/interior/materials.png")
const DECOR := preload("res://art/terrain/interior/decor.png")
const FURNITURE_CELL := 192
const MATERIAL_CELL := 128
const DECOR_CELL := 192
const FURNITURE_INDEX := {
	&"bed": 0, &"hearth": 1, &"table": 2, &"counter": 3,
	&"shelf": 4, &"herbs": 5, &"rack": 6, &"screen": 7,
	&"basket": 8, &"planter": 9, &"chest": 10, &"barrels": 11,
}
static var furniture_regions: Array[Rect2] = []
static var decor_regions: Array[Rect2] = []
static var light_pool: GradientTexture2D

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
	if furniture_regions.is_empty():
		furniture_regions = atlas_regions(FURNITURE, FURNITURE_CELL, 4, 12)
		decor_regions = atlas_regions(DECOR, DECOR_CELL, 2, 4)
		var glow := Gradient.new()
		glow.offsets = PackedFloat32Array([0.0, 0.46, 1.0])
		glow.colors = PackedColorArray([Color("#fff3ceae"), Color("#ffd38e5c"), Color("#ffc57600")])
		light_pool = GradientTexture2D.new()
		light_pool.width = 128
		light_pool.height = 128
		light_pool.fill = GradientTexture2D.FILL_RADIAL
		light_pool.fill_from = Vector2(0.5, 0.5)
		light_pool.fill_to = Vector2(1.0, 0.5)
		light_pool.gradient = glow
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

static func atlas_regions(atlas: Texture2D, cell: int, columns: int, count: int) -> Array[Rect2]:
	var image := atlas.get_image()
	var result: Array[Rect2] = []
	for index in count:
		var origin := Vector2i(index % columns, index / columns) * cell
		var region := image.get_region(Rect2i(origin, Vector2i.ONE * cell)).get_used_rect()
		result.append(Rect2(region.position + origin, region.size))
	return result

func draw_tiled(area: Rect2, column: int, row: int, tint: Color) -> void:
	var source := Vector2(column, row) * MATERIAL_CELL
	for y in range(int(area.position.y), int(area.end.y), MATERIAL_CELL):
		for x in range(int(area.position.x), int(area.end.x), MATERIAL_CELL):
			var tile := Vector2(MATERIAL_CELL, MATERIAL_CELL).min(area.end - Vector2(x, y))
			draw_texture_rect_region(MATERIALS, Rect2(Vector2(x, y), tile), Rect2(source, tile), tint)

func draw_glow(at: Vector2, span: Vector2, strength: float, shade := Color.WHITE) -> void:
	shade.a = strength
	draw_texture_rect(light_pool, Rect2(at - span * 0.5, span), false, shade)

func draw_furniture(kind: StringName, area: Rect2, decorative := false) -> void:
	var source := furniture_regions[FURNITURE_INDEX[kind]]
	var art := area
	if kind == &"screen":
		art = area.grow_individual(0, 19, 0, 0)
	elif kind == &"bed":
		art = area.grow_individual(0, 3, 0, 1)
	elif kind in [&"hearth", &"shelf", &"herbs", &"rack"]:
		art = area.grow_individual(0, 28, 0, 0)
	elif kind in [&"table", &"counter"]:
		art = area.grow_individual(0, 12 if kind == &"table" else 16, 0, 0)
	var shadow := Rect2(area.position + Vector2(4, 4), area.size - Vector2(8, 5))
	draw_glow(shadow.get_center(), shadow.size + Vector2(19, 15), 0.83, Color("#221918"))
	var tint := Color.WHITE
	if kind == &"bed":
		tint = Color.WHITE.lerp(profile.cloth, 0.27)
	# The existing furniture rectangle remains its walkable footprint. Ground decorations are smaller.
	if decorative:
		var factor := minf(art.size.x / source.size.x, art.size.y / source.size.y)
		var size := source.size * factor
		art = Rect2(Vector2(art.get_center().x - size.x * 0.5, art.end.y - size.y).round(), size.round())
	draw_texture_rect_region(FURNITURE, art, source, tint)

func _draw() -> void:
	if furniture_regions.is_empty():
		return
	var masonry: bool = not profile.planks
	var wall: Color = profile.wall
	var cloth: Color = profile.cloth
	var floor_bounds := inner_bounds()
	var wall_tint := Color.WHITE.lerp(wall, 0.32)
	draw_rect(Rect2(Vector2.ZERO, room_size), wall.darkened(0.47))
	draw_tiled(floor_bounds, int(masonry), 0, Color.WHITE.lerp(profile.floor, 0.28))
	draw_tiled(Rect2(12, 7, room_size.x - 24, 42), int(masonry), 1, wall_tint)
	draw_tiled(Rect2(7, 49, 17, room_size.y - 64), int(masonry), 1, wall_tint.darkened(0.23))
	draw_tiled(Rect2(room_size.x - 24, 49, 17, room_size.y - 64), int(masonry), 1, wall_tint.darkened(0.23))
	draw_rect(floor_bounds.grow(-1), wall.darkened(0.44), false, 2)
	draw_rect(Rect2(24, 47, room_size.x - 48, 4), wall.darkened(0.29))
	draw_rect(Rect2(26, room_size.y - 26, room_size.x - 52, 3), wall.darkened(0.23))

	var rug: Rect2 = profile.rug
	var textile: int = 1 if profile.column in [1, 3] else 0
	draw_texture_rect_region(DECOR, rug, decor_regions[textile], Color.WHITE.lerp(cloth, 0.28))
	draw_windows(masonry)
	draw_glow(Vector2(room_size.x * 0.5, room_size.y * 0.45), Vector2(360, 260), 0.14)
	for item: Array in profile.furniture:
		if item[0] == &"hearth":
			var hearth: Rect2 = item[1]
			draw_glow(hearth.get_center() + Vector2(0, 47), Vector2(230, 155), 0.55)
	for item: Array in profile.furniture:
		draw_furniture(item[0], item[1])
	for item: Array in profile.decor:
		draw_furniture(item[0], item[1], true)
	draw_furniture(&"bed", profile.bed)
	draw_threshold(exit_point().x)

func draw_windows(masonry: bool) -> void:
	for x: float in [room_size.x * 0.25, room_size.x * 0.75]:
		draw_glow(Vector2(x, 47), Vector2(104, 81), 0.28, Color("#a2c1e4"))
		draw_texture_rect_region(DECOR, Rect2(x - 15, 6, 30, 39), decor_regions[3 if masonry else 2])
	for x: float in [37.0, room_size.x - 37.0]:
		draw_glow(Vector2(x, 39), Vector2(118, 107), 0.48)
		draw_rect(Rect2(x - 4, 26, 8, 12), Color("#563e35"))
		draw_rect(Rect2(x - 1, 22, 2, 8), Color("#f9d291"))
		draw_rect(Rect2(x - 2, 28, 4, 6), Color("#f5af62"))

func draw_threshold(x: float) -> void:
	var door := Rect2(x - 33, room_size.y - 30, 66, 25)
	draw_tiled(door, 0, 1, Color("#c3a482"))
	draw_rect(door, Color("#583e37"), false, 2)
	draw_rect(Rect2(door.position + Vector2(5, 2), Vector2(56, 3)), Color("#d5b38a"))
	draw_glow(Vector2(x, door.position.y - 11), Vector2(90, 45), 0.26)
