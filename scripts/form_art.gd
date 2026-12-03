extends RefCounted

const ATLAS := preload("res://art/characters/forms.png")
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

static func draw_on(canvas: CanvasItem, kind: StringName, phase: float, moving: bool, galloping := false) -> void:
	var art := frame_texture(kind, pose(kind, phase, moving, galloping))
	var size := 68.0 if kind == &"bat" else 80.0
	var y := -62.0 if kind == &"bat" else -size * (178.0 / CELL)
	canvas.draw_texture_rect(art, Rect2(-size * 0.5, y, size, size), false)
