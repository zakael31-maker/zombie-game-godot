extends RefCounted

const ATLAS := preload("res://art/characters/forms.png")
const HORSE_VERTICAL := preload("res://art/characters/horse_vertical.png")
const CELL := 192
const ROWS := {&"bat": 0, &"horse": 1, &"wolf": 2}
const TROT := [1, 2, 1, 2]
const GALLOP := [1, 2, 3, 2]
const WOLF_RUN := [1, 2, 3, 2]

static var textures: Dictionary = {}

static func frame_texture(kind: StringName, frame: int) -> AtlasTexture:
	var region := Vector2i(frame, ROWS[kind])
	if not textures.has(region):
		var piece := AtlasTexture.new()
		piece.atlas = ATLAS
		piece.region = Rect2(region * CELL, Vector2i.ONE * CELL)
		piece.filter_clip = true
		textures[region] = piece
	return textures[region]

static func pose(kind: StringName, phase: float, moving: bool, galloping := false) -> int:
	var step := posmod(floori(phase / TAU * 4.0), 4)
	if kind == &"bat":
		return step
	if not moving:
		return 0
	if kind == &"wolf":
		return WOLF_RUN[step]
	return GALLOP[step] if galloping else TROT[step]

static func draw_on(canvas: CanvasItem, kind: StringName, phase: float, moving: bool, galloping := false, tint := Color.WHITE) -> void:
	var art := frame_texture(kind, pose(kind, phase, moving, galloping))
	var size := 68.0 if kind == &"bat" else 80.0
	var y := -62.0 if kind == &"bat" else -size * (178.0 / CELL)
	canvas.draw_texture_rect(art, Rect2(-size * 0.5, y, size, size), false, tint)

# Facing indices follow the rider sheet: south, southwest, west, northwest,
# north, northeast, east, southeast.
static func draw_mount(canvas: CanvasItem, facing: int, phase: float, moving: bool, galloping: bool) -> void:
	var frame := pose(&"horse", phase, moving, galloping)
	var size := 80.0
	var rect := Rect2(-size * 0.5, -size * (178.0 / CELL), size, size)
	if facing == 0 or facing in [3, 4, 5]:
		var row := 0 if facing == 0 else 1
		canvas.draw_texture_rect_region(HORSE_VERTICAL, rect, Rect2(frame * CELL, row * CELL, CELL, CELL))
	else:
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0 if facing in [1, 2] else 1.0, 1.0))
		canvas.draw_texture_rect(frame_texture(&"horse", frame), rect, false)
		canvas.draw_set_transform(Vector2.ZERO)

static func mount_seat(facing: int, phase: float, moving: bool, galloping: bool) -> Vector2:
	var stride_lift := [0.0, -1.0, 0.0, -2.0]
	var lift: float = stride_lift[pose(&"horse", phase, moving, galloping)] if moving else 0.0
	if facing == 0:
		return Vector2(0, -32.0 + lift)
	if facing in [3, 4, 5]:
		return Vector2(0, -25.0 + lift)
	return Vector2(5.0 if facing in [1, 2] else -5.0, -22.0 + lift)
