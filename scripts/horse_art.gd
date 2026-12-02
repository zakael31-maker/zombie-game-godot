extends RefCounted

static func draw_on(canvas: CanvasItem, phase: float) -> void:
	var mane := Color("#402e35")
	var coat := Color("#997456")
	var step := sin(phase) * 5.0
	for side in [-1.0, 1.0]:
		canvas.draw_line(Vector2(side * 10, -12), Vector2(side * 11 + step * side, -1), mane, 4)
	canvas.draw_circle(Vector2(-3, -13), 13, mane)
	canvas.draw_circle(Vector2(-3, -14), 11, coat)
	canvas.draw_line(Vector2(-12, -15), Vector2(-23, -8), mane, 4)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(1, -12), Vector2(6, -27), Vector2(16, -27), Vector2(20, -17), Vector2(12, -13)]), coat.lightened(0.16))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(7, -25), Vector2(8, -33), Vector2(12, -27)]), mane)
	canvas.draw_rect(Rect2(15, -23, 2, 2), mane)
	canvas.draw_rect(Rect2(-12, -22, 14, 7), Color("#755066"))
