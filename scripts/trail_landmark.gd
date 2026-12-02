extends Node2D

var is_sign := false

func _draw() -> void:
	var wood := Color("#594539")
	var edge := Color("#2c3130")
	if is_sign:
		draw_rect(Rect2(-2, -25, 5, 26), edge)
		draw_rect(Rect2(-15, -33, 30, 15), edge)
		draw_rect(Rect2(-13, -31, 26, 11), Color("#947153"))
		draw_line(Vector2(-7, -26), Vector2(7, -26), Color("#e6d2a6"), 2)
		draw_line(Vector2(3, -29), Vector2(7, -26), Color("#e6d2a6"), 2)
		draw_line(Vector2(3, -23), Vector2(7, -26), Color("#e6d2a6"), 2)
		return
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.43))
	draw_circle(Vector2.ZERO, 31, Color("#dcab6c14"), true, -1, true)
	draw_circle(Vector2.ZERO, 20, Color("#f8c77d12"), true, -1, true)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-3, -34, 6, 36), edge)
	draw_rect(Rect2(-1, -32, 2, 32), wood)
	draw_rect(Rect2(-8, -45, 16, 15), edge)
	draw_rect(Rect2(-5, -42, 10, 10), Color("#dc9456"))
	draw_rect(Rect2(-2, -42, 4, 9), Color("#f8d79c"))
	draw_colored_polygon(PackedVector2Array([Vector2(-10, -44), Vector2(0, -50), Vector2(10, -44)]), edge)
