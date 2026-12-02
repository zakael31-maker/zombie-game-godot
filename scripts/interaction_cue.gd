extends Node2D

var caption := ""

func show_at(point: Vector2, message: String) -> void:
	position = point.round()
	visible = not message.is_empty()
	if caption != message:
		caption = message
		queue_redraw()

func _ready() -> void:
	z_index = 3
	hide()

func _draw() -> void:
	if caption.is_empty():
		return
	var font := ThemeDB.fallback_font
	var width := ceilf(font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x) + 18.0
	draw_rect(Rect2(-width * 0.5, -24, width, 21), Color("#243632ed"))
	draw_rect(Rect2(-width * 0.5, -24, width, 21), Color("#a38861"), false, 1)
	draw_colored_polygon(PackedVector2Array([Vector2(-4, -3), Vector2(4, -3), Vector2(0, 2)]), Color("#a38861"))
	draw_string(font, Vector2(-width * 0.5 + 9.0, -9), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#ffe7be"))
