extends Node2D

const ROOM := Rect2(0, 0, 1088, 640)
const ORIGIN := Vector2(0, 2080)
const DOOR := Vector2(544, 542)
const BED := Vector2(770, 205)

func _ready() -> void:
	position = ORIGIN
	add_wall(Rect2(82, 78, 924, 27))
	add_wall(Rect2(82, 571, 924, 24))
	add_wall(Rect2(76, 78, 24, 514))
	add_wall(Rect2(984, 78, 24, 514))
	add_wall(Rect2(694, 300, 167, 63))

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
	draw_rect(ROOM, Color("#171f23"))
	draw_rect(Rect2(76, 72, 932, 524), Color("#44363d"))
	draw_rect(Rect2(100, 104, 884, 466), Color("#8c6a55"))
	for index in 38:
		var y := 106 + index * 12
		draw_line(Vector2(100, y), Vector2(984, y), Color("#765744"), 1)
		var offset := 156 if index % 2 == 0 else 224
		for x in range(offset, 980, 174):
			draw_line(Vector2(x, y), Vector2(x, y + 12), Color("#765744"), 1)
	draw_rect(Rect2(347, 213, 264, 210), Color("#7e5263"))
	draw_rect(Rect2(358, 226, 242, 184), Color("#b18977"), false, 3.0)
	draw_rect(Rect2(721, 156, 96, 103), Color("#513d43"))
	draw_rect(Rect2(728, 162, 82, 90), Color("#65785f"))
	draw_rect(Rect2(738, 169, 62, 25), Color("#e0cab0"))
	draw_rect(Rect2(729, 213, 81, 39), Color("#84906b"))
	draw_rect(Rect2(694, 300, 167, 63), Color("#5e483e"))
	draw_circle(Vector2(822, 320), 10, Color("#d4aa6a"))
	draw_rect(Rect2(506, 563, 76, 28), Color("#af8562"))
	draw_arc(DOOR, 14.0, 0.0, TAU, 20, Color("#f7d096"), 2.0, true)
	draw_arc(BED, 14.0, 0.0, TAU, 20, Color("#f7d096"), 2.0, true)
