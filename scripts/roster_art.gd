extends RefCounted

const ATLAS := preload("res://art/characters/roster.png")
const GAITS := preload("res://art/characters/roster_gaits.png")
const CELL := 128
const IDS := [
	"sprout", "zip", "mungchi", "meow",
	"bat", "moon", "count", "rose",
	"wolf", "dash", "bear", "fluff",
]
const BACK_DIRECTIONS := [3, 4, 5]
const REVERSE_DIRECTIONS := [1, 2, 3]
const POSES := {
	&"idle": [0, 0, 0, 0],
	&"walk": [0, 1, 1, 2, 1, 1],
	&"run": [0, 0, 1, 1, 2, 2, 1, 1],
	&"crawl": [1, 0, 0, 2, 0, 0],
	&"attack": [0, 0, 1, 1, 0, 0],
	&"eat": [0, 1, 0, 2, 0, 0],
	&"rest": [0, 0, 0, 0],
}
static var cells: Dictionary = {}
static var gait_cells: Dictionary = {}

static func supports(id: String) -> bool:
	return id in IDS

static func mirrored(direction: int) -> bool:
	return direction in REVERSE_DIRECTIONS

static func frame(id: String, direction: int, gait_frame: int) -> AtlasTexture:
	var index := IDS.find(id)
	var row := floori(index / 4.0) * 2 + (1 if direction in BACK_DIRECTIONS else 0)
	var column := (index % 4) * 3 + gait_frame
	var slot := Vector2i(column, row)
	if not cells.has(slot):
		var texture := AtlasTexture.new()
		texture.atlas = ATLAS
		texture.region = Rect2(slot * CELL, Vector2i.ONE * CELL)
		texture.filter_clip = true
		cells[slot] = texture
	return cells[slot]

static func gait_frame(id: String, direction: int, action: StringName, pose: int) -> AtlasTexture:
	var index := IDS.find(id)
	var row := floori(index / 4.0) * 2 + (1 if direction in BACK_DIRECTIONS else 0)
	var column := (index % 4) * 6 + (3 if action == &"run" else 0) + pose
	var slot := Vector2i(column, row)
	if not gait_cells.has(slot):
		var art := AtlasTexture.new()
		art.atlas = GAITS
		art.region = Rect2(slot * CELL, Vector2i.ONE * CELL)
		art.filter_clip = true
		gait_cells[slot] = art
	return gait_cells[slot]

static func portrait(id: String) -> AtlasTexture:
	var full := frame(id, 0, 0)
	var head := AtlasTexture.new()
	head.atlas = ATLAS
	head.region = Rect2(full.region.position + Vector2(22, 17), Vector2(84, 68))
	head.filter_clip = true
	return head
