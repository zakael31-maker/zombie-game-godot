extends RefCounted

const Regions = preload("res://scripts/world_regions.gd")
const CELL := 192
const LEGACY_GRID := Vector2i(19, 10)
const GRID := (Vector2i(Regions.BOUNDS.size) + Vector2i.ONE * (CELL - 1)) / CELL
const DAY := 300.0

var time := DAY * 0.3
var explored := PackedByteArray()

func restore(state: Dictionary) -> void:
	explored.clear()
	explored.resize(GRID.x * GRID.y)
	var stored: Variant = state.get("explored")
	var source_grid: Variant = state.get("explored_grid", LEGACY_GRID)
	if stored is PackedByteArray and source_grid is Vector2i and source_grid.x > 0 and source_grid.y > 0:
		if stored.size() == source_grid.x * source_grid.y:
			for y in mini(source_grid.y, GRID.y):
				for x in mini(source_grid.x, GRID.x):
					explored[y * GRID.x + x] = stored[y * source_grid.x + x]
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
