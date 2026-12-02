extends RefCounted

const Regions = preload("res://scripts/world_regions.gd")
const CELL := 192
const GRID := Vector2i(19, 10)
const DAY := 300.0

var time := DAY * 0.3
var explored := PackedByteArray()

func restore(state: Dictionary) -> void:
	explored.resize(GRID.x * GRID.y)
	var stored: Variant = state.get("explored")
	if stored is PackedByteArray and stored.size() == explored.size():
		explored = stored
	var clock: Variant = state.get("clock")
	if (clock is int or clock is float) and is_finite(float(clock)):
		time = fposmod(float(clock), DAY)

func reveal(point: Vector2) -> bool:
	var center := Vector2i((point / CELL).floor())
	var changed := false
	for y in range(maxi(0, center.y - 1), mini(GRID.y, center.y + 2)):
		for x in range(maxi(0, center.x - 1), mini(GRID.x, center.x + 2)):
			var index := y * GRID.x + x
			if explored[index] == 0:
				explored[index] = 1
				changed = true
	return changed

func night() -> float:
	return pow(clampf(cos(time / DAY * TAU) * 1.4 - 0.15, 0.0, 1.0), 0.8)

func stamp() -> String:
	var minutes := int(time / DAY * 1440.0)
	return "%02d:%02d" % [minutes / 60, minutes % 60]
